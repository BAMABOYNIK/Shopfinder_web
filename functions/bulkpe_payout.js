'use strict';
const {name: APP_NAME} = require("./app_branding.json");
/* eslint-disable require-jsdoc, no-control-regex */


const crypto = require("crypto");
const admin = require("firebase-admin");
const {defineSecret} = require("firebase-functions/params");
const {onCall, onRequest, HttpsError} = require("firebase-functions/v2/https");
const {onDocumentWritten} = require("firebase-functions/v2/firestore");
const {onSchedule} = require("firebase-functions/v2/scheduler");

const {decrypt} = require("./payments/security/accountSecurity");
const {
  BulkpeApiError,
  createBulkpeClient,
  normalizePayoutResponse,
  sanitizePayoutResponse,
} = require("./payments/providers/bulkpe");

const REGION = "us-central1";
const BULKPE_API_KEY = defineSecret("BULKPE_API_KEY");
const BULKPE_WEBHOOK_SECRET = defineSecret("BULKPE_WEBHOOK_SECRET");
const ACCOUNT_ENCRYPTION_KEY = defineSecret("ACCOUNT_ENCRYPTION_KEY");

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
const Timestamp = admin.firestore.Timestamp;

const TERMINAL_STATUSES = new Set(["completed", "failed", "rejected"]);
const RECONCILE_STATUSES = [
  "payout_initiating",
  "payout_processing",
  "payout_uncertain",
];

function now() {
  return Timestamp.now();
}

function money(value) {
  const number = Number(value || 0);
  return Math.round(number * 100) / 100;
}

function clean(value, maxLength = 240) {
  return String(value ?? "")
      .replace(/[\u0000-\u001F\u007F]/g, " ")
      .replace(/\s+/g, " ")
      .trim()
      .slice(0, maxLength);
}

function requireAdmin(auth) {
  if (!auth) {
    throw new HttpsError("unauthenticated", "Login required.");
  }
  if (auth.token?.admin !== true) {
    throw new HttpsError("permission-denied", "Admin required.");
  }
  return auth.uid;
}

function bulkpeReferenceId(requestId) {
  return `SFW${requestId}`;
}

function requestIdFromReference(referenceId) {
  const value = clean(referenceId, 120);
  if (!/^SFW[A-Za-z0-9_-]{8,100}$/.test(value)) return "";
  return value.slice(3);
}

function isBulkpeProvider(value) {
  return ["bulkpe", "bulkpe_payout"].includes(
      clean(value, 40).toLowerCase(),
  );
}

async function walletSettings() {
  const snapshot = await db.collection("walletSettings").doc("default").get();
  return {
    payoutProvider: "bulkpe",
    bulkpeBankPaymentMode: "IMPS",
    ...(snapshot.exists ? snapshot.data() : {}),
  };
}

function choosePaymentMode(request, settings) {
  if (request.paymentMethod === "upi") return "UPI";

  const configured = clean(
      settings.bulkpeBankPaymentMode || "IMPS",
      16,
  ).toUpperCase();
  const allowed = ["IMPS", "NEFT", "RTGS"];
  let mode = allowed.includes(configured) ? configured : "IMPS";
  const amount = money(request.amount);

  if (mode === "IMPS" && amount > 500000) mode = "NEFT";
  if (mode === "RTGS" && amount < 200000) mode = "IMPS";
  return mode;
}

function payoutDestination(request, settings) {
  const paymentMode = choosePaymentMode(request, settings);
  if (request.paymentMethod === "upi") {
    const upi = decrypt(request.upiIdEncrypted);
    if (!/^[\w.-]{2,256}@[a-zA-Z]{2,64}$/.test(upi)) {
      throw new Error("Saved UPI beneficiary is invalid.");
    }
    if (money(request.amount) > 100000) {
      throw new Error("Bulkpe UPI payouts cannot exceed ₹1,00,000.");
    }
    return {paymentMode, upi};
  }

  const accountNumber = decrypt(request.accountNumberEncrypted);
  const ifsc = clean(request.ifscCode, 11).toUpperCase();
  if (!/^\d{6,24}$/.test(accountNumber)) {
    throw new Error("Saved bank account is invalid.");
  }
  if (!/^[A-Z]{4}0[A-Z0-9]{6}$/.test(ifsc)) {
    throw new Error("Saved IFSC is invalid.");
  }
  return {paymentMode, accountNumber, ifsc};
}

async function claimApprovedPayout(requestId, settings) {
  const requestRef = db.collection("redeemRequests").doc(requestId);
  return db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(requestRef);
    if (!snapshot.exists) return null;
    const request = snapshot.data();
    const provider = request.payoutProvider || settings.payoutProvider;
    if (provider === "union_bank_bulk") return null;

    if (request.status !== "approved" || !isBulkpeProvider(provider)) {
      return null;
    }
    if ((request.failedSecurityChecks || []).length > 0) {
      transaction.update(requestRef, {
        status: "payout_manual_review",
        remarks: "Bulkpe payout blocked because security checks are not clean.",
        updatedAt: now(),
      });
      return null;
    }

    const referenceId = request.bulkpeReferenceId ||
      bulkpeReferenceId(requestId);
    transaction.update(requestRef, {
      payoutProvider: "bulkpe",
      bulkpeReferenceId: referenceId,
      bulkpePaymentMode: choosePaymentMode(request, settings),
      status: "payout_initiating",
      payoutAttemptCount: FieldValue.increment(1),
      payoutInitiatedAt: now(),
      updatedAt: now(),
      remarks: "Secure payout request is being sent to Bulkpe.",
    });

    return {
      id: requestId,
      ...request,
      payoutProvider: "bulkpe",
      bulkpeReferenceId: referenceId,
    };
  });
}

function finalStatus(status) {
  return clean(status, 32).toUpperCase();
}

async function applyPayoutStatus(requestId, normalized, rawPayload, source) {
  const requestRef = db.collection("redeemRequests").doc(requestId);
  const providerStatus = finalStatus(normalized.providerStatus);
  const safeResponse = sanitizePayoutResponse(rawPayload);

  return db.runTransaction(async (transaction) => {
    const requestSnapshot = await transaction.get(requestRef);
    if (!requestSnapshot.exists) return {ignored: true, reason: "not_found"};
    const request = requestSnapshot.data();

    if (TERMINAL_STATUSES.has(request.status)) {
      return {ignored: true, reason: `already_${request.status}`};
    }

    const responseReference = clean(normalized.referenceId, 120);
    if (
      responseReference &&
      request.bulkpeReferenceId &&
      responseReference !== request.bulkpeReferenceId
    ) {
      transaction.update(requestRef, {
        status: "payout_manual_review",
        bulkpeLastResponse: safeResponse,
        bulkpeLastStatusSource: source,
        remarks: "Bulkpe reference did not match this withdrawal.",
        updatedAt: now(),
      });
      return {ignored: true, reason: "reference_mismatch"};
    }

    const responseAmount = normalized.amount;
    if (
      responseAmount !== null &&
      Math.abs(money(responseAmount) - money(request.amount)) > 0.01
    ) {
      transaction.update(requestRef, {
        status: "payout_manual_review",
        bulkpeLastResponse: safeResponse,
        bulkpeLastStatusSource: source,
        remarks: "Bulkpe amount did not match this withdrawal.",
        updatedAt: now(),
      });
      return {ignored: true, reason: "amount_mismatch"};
    }

    const existingTransactionId = clean(request.bulkpeTransactionId, 120);
    const receivedTransactionId = clean(normalized.transactionId, 120);
    if (
      existingTransactionId &&
      receivedTransactionId &&
      existingTransactionId !== receivedTransactionId
    ) {
      transaction.update(requestRef, {
        status: "payout_manual_review",
        bulkpeLastResponse: safeResponse,
        bulkpeLastStatusSource: source,
        remarks: "Bulkpe transaction ID changed unexpectedly.",
        updatedAt: now(),
      });
      return {ignored: true, reason: "transaction_mismatch"};
    }

    const commonUpdate = {
      payoutProvider: "bulkpe",
      bulkpeProviderStatus: providerStatus || null,
      bulkpeTransactionId: receivedTransactionId ||
        request.bulkpeTransactionId || null,
      bulkpeUtr: normalized.utr || request.bulkpeUtr || null,
      bulkpeProviderCharge: normalized.charge ??
        request.bulkpeProviderCharge ?? null,
      bulkpeProviderGst: normalized.gst ?? request.bulkpeProviderGst ?? null,
      bulkpeLastResponse: safeResponse,
      bulkpeLastStatusSource: source,
      bulkpeLastStatusAt: now(),
      updatedAt: now(),
    };

    if (providerStatus === "SUCCESS") {
      const withdrawalAmount = money(request.amount);
      const userPayoutCharge = money(request.userPayoutCharge || 0);
      const totalUserDebit = money(
          request.totalUserDebit || withdrawalAmount + userPayoutCharge,
      );
      const lockedAmount = money(request.lockedAmount || totalUserDebit);
      const withdrawalLedgerRef = db.collection("walletLedger")
          .doc(`${request.userUid}_${requestId}_withdraw_debit`);
      const chargeLedgerRef = db.collection("walletLedger")
          .doc(`${request.userUid}_${requestId}_payout_charge`);
      const withdrawalLedger = await transaction.get(withdrawalLedgerRef);
      const chargeLedger = userPayoutCharge > 0 ?
        await transaction.get(chargeLedgerRef) :
        null;

      if (withdrawalLedger.exists || chargeLedger?.exists) {
        transaction.update(requestRef, {
          ...commonUpdate,
          status: "payout_manual_review",
          remarks: "Existing payout ledger needs admin reconciliation.",
        });
        return {ignored: true, reason: "ledger_already_exists"};
      }

      transaction.set(withdrawalLedgerRef, {
        userUid: request.userUid,
        direction: "debit",
        type: "withdrawal",
        ruleCode: "bulkpe_withdrawal",
        amount: withdrawalAmount,
        redeemRequestId: requestId,
        transactionId: receivedTransactionId || null,
        utr: normalized.utr || null,
        payoutProvider: "bulkpe",
        status: "posted",
        createdAt: now(),
      });

      if (userPayoutCharge > 0) {
        transaction.set(chargeLedgerRef, {
          userUid: request.userUid,
          direction: "debit",
          type: "payout_charge",
          ruleCode: "user_payout_charge",
          amount: userPayoutCharge,
          withdrawalAmount,
          redeemRequestId: requestId,
          transactionId: receivedTransactionId || null,
          payoutProvider: "bulkpe",
          status: "posted",
          createdAt: now(),
        });
      }

      transaction.update(db.collection("users").doc(request.userUid), {
        walletBalance: FieldValue.increment(-totalUserDebit),
        lockedWalletBalance: FieldValue.increment(-lockedAmount),
        totalWithdrawn: FieldValue.increment(withdrawalAmount),
        totalPayoutCharges: FieldValue.increment(userPayoutCharge),
        updatedAt: now(),
      });

      const notificationRef = db.collection("users")
          .doc(request.userUid)
          .collection("notifications")
          .doc(`payout_completed_${requestId}`);
      const utrText = normalized.utr ? ` UTR: ${normalized.utr}.` : "";
      transaction.set(notificationRef, {
        userUid: request.userUid,
        type: "payout_completed",
        title: "Payment transferred",
        message: `Your withdrawal of ₹${withdrawalAmount.toFixed(2)} ` +
          `has been transferred successfully.${utrText}`,
        amount: withdrawalAmount,
        redeemRequestId: requestId,
        redeemId: request.redeemId || null,
        transactionId: receivedTransactionId || null,
        utr: normalized.utr || null,
        isRead: false,
        createdAt: now(),
        updatedAt: now(),
      }, {merge: true});

      transaction.update(requestRef, {
        ...commonUpdate,
        status: "completed",
        transactionId: receivedTransactionId || null,
        utr: normalized.utr || null,
        payoutConfirmationMode: `bulkpe_${source}`,
        lockedAmount: 0,
        processedAt: now(),
        remarks: normalized.utr ?
          `Bulkpe payout completed. UTR: ${normalized.utr}` :
          "Bulkpe payout completed.",
      });
      return {success: true, status: "completed"};
    }

    if (providerStatus === "FAILED") {
      const lockedAmount = money(
          request.lockedAmount || request.totalUserDebit || request.amount,
      );
      if (lockedAmount > 0) {
        transaction.update(db.collection("users").doc(request.userUid), {
          availableWalletBalance: FieldValue.increment(lockedAmount),
          lockedWalletBalance: FieldValue.increment(-lockedAmount),
          updatedAt: now(),
        });
      }

      const reason = clean(
          normalized.message || "Bulkpe marked the payout as failed.",
          500,
      );
      transaction.set(
          db.collection("users")
              .doc(request.userUid)
              .collection("notifications")
              .doc(`payout_failed_${requestId}`),
          {
            userUid: request.userUid,
            type: "payout_failed",
            title: "Withdrawal failed",
            message: `Your withdrawal of ₹${
              money(request.amount).toFixed(2)
            } ` +
            "could not be transferred. The amount has been unlocked.",
            amount: money(request.amount),
            redeemRequestId: requestId,
            redeemId: request.redeemId || null,
            isRead: false,
            createdAt: now(),
            updatedAt: now(),
          },
          {merge: true},
      );
      transaction.update(requestRef, {
        ...commonUpdate,
        status: "failed",
        lockedAmount: 0,
        failureReason: reason,
        processedAt: now(),
        remarks: `${reason} Amount unlocked.`,
      });
      return {success: false, status: "failed"};
    }

    if (providerStatus === "PENDING") {
      transaction.update(requestRef, {
        ...commonUpdate,
        status: "payout_processing",
        remarks: normalized.message || "Bulkpe payout is processing.",
      });
      return {success: true, status: "payout_processing"};
    }

    transaction.update(requestRef, {
      ...commonUpdate,
      status: "payout_uncertain",
      remarks: normalized.message ||
        "Bulkpe returned an unknown status. Funds remain locked.",
    });
    return {success: false, status: "payout_uncertain"};
  });
}

async function recordInitiationError(requestId, error) {
  const requestRef = db.collection("redeemRequests").doc(requestId);
  const httpStatus = Number(error?.httpStatus || 0) || null;
  const providerError = error instanceof BulkpeApiError;
  const configurationError = !providerError ||
    [401, 403].includes(httpStatus) ||
    /not configured/i.test(String(error?.message || ""));
  const status = configurationError ?
    "payout_configuration_error" :
    providerError && error.providerResponded && !error.ambiguous ?
      "payout_provider_error" :
      "payout_uncertain";

  await requestRef.set({
    status,
    bulkpeLastError: clean(error?.message || "Bulkpe initiation failed.", 500),
    bulkpeLastHttpStatus: httpStatus,
    bulkpeProviderResponded: error?.providerResponded === true,
    bulkpeAmbiguousResult: error?.ambiguous === true,
    bulkpeLastStatusAt: now(),
    updatedAt: now(),
    remarks: configurationError ?
      "Bulkpe credentials or access must be fixed. Funds remain locked." :
      "Bulkpe result is not final. Funds remain locked to prevent duplicates.",
  }, {merge: true});
  return {success: false, status};
}

async function processApprovedPayout(requestId) {
  const settings = await walletSettings();
  if (!isBulkpeProvider(settings.payoutProvider)) {
    return {skipped: true, reason: "provider_disabled"};
  }

  const request = await claimApprovedPayout(requestId, settings);
  if (!request) return {skipped: true, reason: "not_approved"};

  try {
    const destination = payoutDestination(request, settings);
    const client = createBulkpeClient({apiKey: BULKPE_API_KEY.value()});
    const response = await client.initiatePayout({
      amount: request.amount,
      paymentMode: destination.paymentMode,
      referenceId: request.bulkpeReferenceId,
      transactionNote: `${APP_NAME} withdrawal ${request.redeemId || requestId}`,
      beneficiaryName: request.accountHolderName || `${APP_NAME} User`,
      accountNumber: destination.accountNumber,
      ifsc: destination.ifsc,
      upi: destination.upi,
    });
    const normalized = normalizePayoutResponse(response);
    return applyPayoutStatus(
        requestId,
        normalized,
        response,
        "initiate_response",
    );
  } catch (error) {
    console.error("Bulkpe payout initiation did not finish.", {
      requestId,
      name: error?.name,
      httpStatus: error?.httpStatus || null,
      providerResponded: error?.providerResponded === true,
      ambiguous: error?.ambiguous === true,
    });
    return recordInitiationError(requestId, error);
  }
}

async function recordRefreshError(requestId, error, source) {
  await db.collection("redeemRequests").doc(requestId).set({
    bulkpeLastError: clean(error?.message || "Status refresh failed.", 500),
    bulkpeLastHttpStatus: Number(error?.httpStatus || 0) || null,
    bulkpeLastStatusSource: source,
    bulkpeLastStatusAt: now(),
    updatedAt: now(),
  }, {merge: true});
}

async function refreshPayoutStatus(requestId, source) {
  const requestRef = db.collection("redeemRequests").doc(requestId);
  const requestSnapshot = await requestRef.get();
  if (!requestSnapshot.exists) return {skipped: true, reason: "not_found"};
  const request = requestSnapshot.data();
  if (TERMINAL_STATUSES.has(request.status)) {
    return {skipped: true, reason: `already_${request.status}`};
  }
  if (!request.bulkpeReferenceId) {
    return {skipped: true, reason: "reference_missing"};
  }

  try {
    const client = createBulkpeClient({apiKey: BULKPE_API_KEY.value()});
    const response = await client.fetchStatus({
      referenceId: request.bulkpeReferenceId,
    });
    return applyPayoutStatus(
        requestId,
        normalizePayoutResponse(response),
        response,
        source,
    );
  } catch (error) {
    console.error("Bulkpe status refresh failed.", {
      requestId,
      source,
      httpStatus: error?.httpStatus || null,
    });
    await recordRefreshError(requestId, error, source);
    return {success: false, status: request.status};
  }
}

function secretMatches(received, expected) {
  const left = Buffer.from(clean(received, 512));
  const right = Buffer.from(clean(expected, 512));
  return left.length > 0 &&
    left.length === right.length &&
    crypto.timingSafeEqual(left, right);
}

exports.processBulkpeApprovedPayout = onDocumentWritten(
    {
      document: "redeemRequests/{requestId}",
      region: REGION,
      secrets: [BULKPE_API_KEY, ACCOUNT_ENCRYPTION_KEY],
      timeoutSeconds: 60,
    },
    async (event) => {
      const beforeStatus = event.data?.before?.exists ?
      event.data.before.data()?.status :
      null;
      const afterStatus = event.data?.after?.exists ?
      event.data.after.data()?.status :
      null;
      if (
        afterStatus !== "approved" ||
        beforeStatus === "approved"
      ) return null;
      return processApprovedPayout(event.params.requestId);
    },
);

exports.bulkpeWebhook = onRequest(
    {
      region: REGION,
      secrets: [BULKPE_API_KEY, BULKPE_WEBHOOK_SECRET],
      timeoutSeconds: 60,
    },
    async (request, response) => {
      if (request.method !== "POST") {
        response.status(405).send("Method not allowed");
        return;
      }

      const receivedSecret = request.get("x-bulkpe-webhook-secret") ||
      request.query.token || "";
      if (!secretMatches(receivedSecret, BULKPE_WEBHOOK_SECRET.value())) {
        response.status(401).send("Unauthorized");
        return;
      }

      const payload = request.body && typeof request.body === "object" ?
      request.body :
      {};
      const data = payload.data && typeof payload.data === "object" ?
      payload.data :
      payload;
      if (clean(data.type, 20).toUpperCase() !== "DEBIT") {
        response.status(202).json({received: true, ignored: "not_debit"});
        return;
      }

      const referenceId = clean(data.reference_id, 120);
      const requestId = requestIdFromReference(referenceId);
      if (!requestId) {
        response.status(202).json({
          received: true,
          ignored: "unknown_reference",
        });
        return;
      }

      // Bulkpe's public docs do not define a webhook signature. The callback is
      // therefore treated only as a prompt; the final status is fetched again
      // from Bulkpe using the server-side API key before changing wallet money.
      await refreshPayoutStatus(requestId, "webhook_requery");
      response.status(200).json({received: true});
    },
);

exports.reconcileBulkpePayouts = onSchedule(
    {
      schedule: "every 10 minutes",
      timeZone: "Asia/Kolkata",
      region: REGION,
      secrets: [BULKPE_API_KEY],
      timeoutSeconds: 300,
    },
    async () => {
      const snapshot = await db.collection("redeemRequests")
          .where("status", "in", RECONCILE_STATUSES)
          .limit(50)
          .get();
      const results = [];
      for (const document of snapshot.docs) {
        results.push(await refreshPayoutStatus(
            document.id,
            "scheduled_reconcile",
        ));
      }
      console.log("Bulkpe reconciliation finished.", {
        checked: snapshot.size,
        finalised: results.filter((item) =>
          ["completed", "failed"].includes(item?.status),
        ).length,
      });
    },
);

exports.adminRefreshBulkpePayout = onCall(
    {
      region: REGION,
      secrets: [BULKPE_API_KEY],
      timeoutSeconds: 60,
    },
    async (request) => {
      requireAdmin(request.auth);
      const requestId = clean(request.data?.requestId, 160);
      if (!requestId) {
        throw new HttpsError("invalid-argument", "Request ID is required.");
      }
      return refreshPayoutStatus(requestId, "admin_refresh");
    },
);

exports.adminStartBulkpePayout = onCall(
    {
      region: REGION,
      secrets: [BULKPE_API_KEY, ACCOUNT_ENCRYPTION_KEY],
      timeoutSeconds: 60,
    },
    async (request) => {
      requireAdmin(request.auth);
      const requestId = clean(request.data?.requestId, 160);
      if (!requestId) {
        throw new HttpsError("invalid-argument", "Request ID is required.");
      }

      const requestRef = db.collection("redeemRequests").doc(requestId);
      await db.runTransaction(async (transaction) => {
        const snapshot = await transaction.get(requestRef);
        if (!snapshot.exists) {
          throw new HttpsError("not-found", "Withdrawal request not found.");
        }
        const value = snapshot.data();
        if (value.status === "approved") return;
        const definitelyRejected =
        ["payout_configuration_error", "payout_provider_error"]
            .includes(value.status) &&
        value.bulkpeProviderResponded === true &&
        value.bulkpeAmbiguousResult !== true;
        if (!definitelyRejected) {
          throw new HttpsError(
              "failed-precondition",
              "This payout may already have reached Bulkpe. " +
              "Refresh its status instead.",
          );
        }
        transaction.update(requestRef, {
          status: "approved",
          updatedAt: now(),
          remarks: "Admin requested a safe Bulkpe retry.",
        });
      });
      return processApprovedPayout(requestId);
    },
);

exports.adminFetchBulkpeBalance = onCall(
    {
      region: REGION,
      secrets: [BULKPE_API_KEY],
      timeoutSeconds: 30,
    },
    async (request) => {
      requireAdmin(request.auth);
      const client = createBulkpeClient({apiKey: BULKPE_API_KEY.value()});
      const payload = await client.fetchBalance();
      const data = payload?.data && typeof payload.data === "object" ?
      payload.data :
      {};
      return {
        success: payload?.status === true,
        balance: money(data.Balance ?? data.balance),
        yetToSettle: money(data.yetToSettle),
        fetchedAt: new Date().toISOString(),
      };
    },
);

exports._private = {
  bulkpeReferenceId,
  choosePaymentMode,
  requestIdFromReference,
  secretMatches,
};
