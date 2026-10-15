'use strict';

const functions = require('firebase-functions');
const admin = require('firebase-admin');

const {
  decrypt,
  encrypt,
  fingerprint,
  maskAccount,
  maskUpi,
} = require('./payments/security/accountSecurity');
const {
  getVerificationProvider,
} = require('./payments/providers/verificationProvider');

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
const Timestamp = admin.firestore.Timestamp;

const COLLECTIONS = Object.freeze({
  users: 'users',
  walletLedger: 'walletLedger',
  redeemRequests: 'redeemRequests',
  fraudLogs: 'fraudLogs',
  walletSettings: 'walletSettings',
  payoutBatches: 'payoutBatches',
  verificationLogs: 'verificationLogs',
});

const DEFAULT_SETTINGS = Object.freeze({
  minWithdrawAmount: 100,
  autoPayoutLimit: 500,
  maxWithdrawalsPerMonth: 3,
  maxActiveBeneficiaries: 4,
  verificationFee: 2,
  verificationProvider: 'cashfree',
  fraudFreezeScore: 100,
  reviewScore: 60,
  unionCsvMaxRows: 2000,
});

function money(value) {
  const number = Number(value || 0);
  return Math.round(number * 100) / 100;
}

function now() {
  return Timestamp.now();
}

function requireAuth(context) {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required.');
  }
  return context.auth.uid;
}

function requireAdmin(context) {
  const uid = requireAuth(context);
  if (context.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admin required.');
  }
  return uid;
}

async function getWalletSettings() {
  const doc = await db.collection(COLLECTIONS.walletSettings).doc('default').get();
  return {...DEFAULT_SETTINGS, ...(doc.exists ? doc.data() : {})};
}

function normalizeAccount(value) {
  const account = String(value || '').replace(/\s+/g, '');
  if (!/^\d{6,24}$/.test(account)) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Account number must contain 6 to 24 digits.',
    );
  }
  return account;
}

function normalizeIfsc(value) {
  const ifsc = String(value || '').trim().toUpperCase();
  if (!/^[A-Z]{4}0[A-Z0-9]{6}$/.test(ifsc)) {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid IFSC code.');
  }
  return ifsc;
}

function normalizeUpi(value) {
  const upi = String(value || '').trim().toLowerCase();
  if (!/^[\w.-]{2,256}@[a-zA-Z]{2,64}$/.test(upi)) {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid UPI ID.');
  }
  return upi;
}

function normalizeName(value) {
  const name = String(value || '')
    .replace(/[^\p{L}\p{N} .'-]/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, 80);
  if (name.length < 2) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Account holder name is required.',
    );
  }
  return name;
}

function csvField(value, maxLength) {
  let text = String(value ?? '')
    .replace(/[\u0000-\u001F\u007F]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, maxLength);
  if (/[",\r\n]/.test(text)) text = `"${text.replace(/"/g, '""')}"`;
  return text;
}

function beneficiaryCollection(uid) {
  return db.collection(COLLECTIONS.users).doc(uid).collection('payoutMethods');
}

function verificationLedgerId(uid, attemptId, suffix) {
  return `${uid}_${attemptId}_verification_${suffix}`;
}

async function reserveVerificationFee({uid, amount, attemptId, methodType}) {
  if (amount <= 0) return;

  await db.runTransaction(async (transaction) => {
    const userRef = db.collection(COLLECTIONS.users).doc(uid);
    const userDoc = await transaction.get(userRef);
    if (!userDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'User not found.');
    }
    const user = userDoc.data();
    const available = money(
      user.availableWalletBalance ?? user.walletBalance ?? 0,
    );
    if (available < amount) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `At least ₹${amount.toFixed(2)} is required for verification.`,
      );
    }

    transaction.update(userRef, {
      availableWalletBalance: FieldValue.increment(-amount),
      verificationLockedBalance: FieldValue.increment(amount),
      updatedAt: now(),
    });
    transaction.set(
      db.collection(COLLECTIONS.verificationLogs).doc(attemptId),
      {
        userUid: uid,
        methodType,
        amount,
        state: 'reserved',
        createdAt: now(),
        updatedAt: now(),
      },
    );
  });
}

async function captureVerificationFee({
  uid,
  amount,
  attemptId,
  methodType,
  provider,
  providerReference,
  success,
  failureReason,
}) {
  await db.runTransaction(async (transaction) => {
    const logRef = db.collection(COLLECTIONS.verificationLogs).doc(attemptId);
    const logDoc = await transaction.get(logRef);
    if (!logDoc.exists || logDoc.data().state !== 'reserved') return;

    if (amount > 0) {
      transaction.update(db.collection(COLLECTIONS.users).doc(uid), {
        walletBalance: FieldValue.increment(-amount),
        verificationLockedBalance: FieldValue.increment(-amount),
        updatedAt: now(),
      });
      transaction.set(
        db.collection(COLLECTIONS.walletLedger)
          .doc(verificationLedgerId(uid, attemptId, 'debit')),
        {
          userUid: uid,
          direction: 'debit',
          type: 'verification',
          ruleCode: 'beneficiary_verification_fee',
          amount,
          verificationAttemptId: attemptId,
          methodType,
          provider,
          status: 'posted',
          createdAt: now(),
        },
      );
    }

    transaction.update(logRef, {
      state: success ? 'verified' : 'provider_rejected',
      success,
      provider,
      providerReference: providerReference || null,
      failureReason: failureReason || null,
      completedAt: now(),
      updatedAt: now(),
    });
  });
}

async function captureSuccessfulVerificationAndSave({
  uid,
  amount,
  attemptId,
  methodType,
  provider,
  providerReference,
  methodRef,
  methodPayload,
}) {
  await db.runTransaction(async (transaction) => {
    const logRef = db.collection(COLLECTIONS.verificationLogs).doc(attemptId);
    const logDoc = await transaction.get(logRef);
    if (!logDoc.exists || logDoc.data().state !== 'reserved') {
      throw new functions.https.HttpsError(
        'aborted',
        'Verification attempt is no longer reservable.',
      );
    }

    if (amount > 0) {
      transaction.update(db.collection(COLLECTIONS.users).doc(uid), {
        walletBalance: FieldValue.increment(-amount),
        verificationLockedBalance: FieldValue.increment(-amount),
        updatedAt: now(),
      });
      transaction.set(
        db.collection(COLLECTIONS.walletLedger)
          .doc(verificationLedgerId(uid, attemptId, 'debit')),
        {
          userUid: uid,
          direction: 'debit',
          type: 'verification',
          ruleCode: 'beneficiary_verification_fee',
          amount,
          verificationAttemptId: attemptId,
          methodType,
          provider,
          status: 'posted',
          createdAt: now(),
        },
      );
    }

    transaction.update(logRef, {
      state: 'verified',
      success: true,
      provider,
      providerReference: providerReference || null,
      completedAt: now(),
      updatedAt: now(),
    });
    transaction.set(methodRef, methodPayload, {merge: true});
  });
}

async function releaseVerificationFee({
  uid,
  amount,
  attemptId,
  failureReason,
}) {
  await db.runTransaction(async (transaction) => {
    const logRef = db.collection(COLLECTIONS.verificationLogs).doc(attemptId);
    const logDoc = await transaction.get(logRef);
    if (!logDoc.exists || logDoc.data().state !== 'reserved') return;

    if (amount > 0) {
      transaction.update(db.collection(COLLECTIONS.users).doc(uid), {
        availableWalletBalance: FieldValue.increment(amount),
        verificationLockedBalance: FieldValue.increment(-amount),
        updatedAt: now(),
      });
    }
    transaction.update(logRef, {
      state: 'released',
      failureReason: failureReason || 'Provider was not reached.',
      updatedAt: now(),
    });
  });
}

/*
exports.savePayoutMethod = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const type = String(data.paymentMethod || data.type || '').trim().toLowerCase();
  if (!['bank', 'upi'].includes(type)) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Payment method must be bank or UPI.',
    );
  }

  const settings = await getWalletSettings();
  const accountNumber = type === 'bank'
    ? normalizeAccount(data.accountNumber)
    : null;
  const ifsc = type === 'bank' ? normalizeIfsc(data.ifsc || data.ifscCode) : null;
  const upiId = type === 'upi' ? normalizeUpi(data.upiId) : null;
  const submittedName = type === 'bank'
    ? normalizeName(data.accountHolderName)
    : String(data.accountHolderName || '').trim();
  const methodFingerprint = type === 'bank'
    ? fingerprint(type, accountNumber, ifsc)
    : fingerprint(type, upiId);

  const methods = beneficiaryCollection(uid);
  const duplicateSnap = await methods
    .where('fingerprint', '==', methodFingerprint)
    .limit(1)
    .get();

  if (!duplicateSnap.empty) {
    const existing = duplicateSnap.docs[0];
    const value = existing.data();
    if (value.active === true && value.verified === true) {
      return {
        success: true,
        methodId: existing.id,
        beneficiaryId: existing.id,
        accountHolderName: value.accountHolderName || '',
        alreadyVerified: true,
        verificationFeeCharged: 0,
      };
    }
  }

  const activeSnap = await methods.where('active', '==', true).get();
  if (activeSnap.size >= Number(settings.maxActiveBeneficiaries || 4)) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Maximum ${settings.maxActiveBeneficiaries || 4} active beneficiaries allowed. Delete one before adding another.`,
    );
  }

  const fee = money(settings.verificationFee);
  const attemptRef = db.collection(COLLECTIONS.verificationLogs).doc();
  await reserveVerificationFee({
    uid,
    amount: fee,
    attemptId: attemptRef.id,
    methodType: type,
  });

  const provider = getVerificationProvider(settings);
  let result;
  try {
    result = type === 'bank'
      ? await provider.verifyBank({
        accountNumber,
        ifsc,
        accountHolderName: submittedName,
        phone: String(data.phone || ''),
      })
      : await provider.verifyUpi({upiId});
  } catch (error) {
    if (error.providerResponded === false) {
      await releaseVerificationFee({
        uid,
        amount: fee,
        attemptId: attemptRef.id,
        failureReason: error.message,
      });
    } else {
      await captureVerificationFee({
        uid,
        amount: fee,
        attemptId: attemptRef.id,
        methodType: type,
        provider: provider.name,
        success: false,
        failureReason: error.message,
      });
    }
    throw error;
  }

  if (result.valid !== true) {
    await captureVerificationFee({
      uid,
      amount: fee,
      attemptId: attemptRef.id,
      methodType: type,
      provider: result.provider || provider.name,
      providerReference: result.reference,
      success: false,
      failureReason: 'Provider could not verify details.',
    });
    throw new functions.https.HttpsError(
      'failed-precondition',
      'The payout details could not be verified.',
    );
  }

  const verifiedName = normalizeName(
    result.accountHolderName || submittedName || 'Verified UPI User',
  );
  const methodRef = duplicateSnap.empty
    ? methods.doc(methodFingerprint)
    : duplicateSnap.docs[0].ref;
  const payload = {
    type,
    active: true,
    verified: true,
    isDefault: activeSnap.empty,
    fingerprint: methodFingerprint,
    provider: result.provider || provider.name,
    providerReference: result.reference || null,
    accountHolderName: verifiedName,
    verificationCharge: fee,
    verificationAttemptId: attemptRef.id,
    verifiedAt: now(),
    updatedAt: now(),
    createdAt: now(),
  };

  if (type === 'bank') {
    payload.accountNumberEncrypted = encrypt(accountNumber);
    payload.accountNumberMasked = maskAccount(accountNumber);
    payload.ifsc = ifsc;
    payload.branchName = String(data.branchName || '').trim().slice(0, 80);
  } else {
    payload.upiIdEncrypted = encrypt(upiId);
    payload.upiIdMasked = maskUpi(upiId);
  }

  await captureSuccessfulVerificationAndSave({
    uid,
    amount: fee,
    attemptId: attemptRef.id,
    methodType: type,
    provider: result.provider || provider.name,
    providerReference: result.reference,
    methodRef,
    methodPayload: payload,
  });

  return {
    success: true,
    methodId: methodRef.id,
    beneficiaryId: methodRef.id,
    accountHolderName: verifiedName,
    alreadyVerified: false,
    verificationFeeCharged: fee,
  };
});*/

exports.savePayoutMethod = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);

  const type = String(
    data.paymentMethod || data.type || '',
  ).trim().toLowerCase();

  if (!['bank', 'upi'].includes(type)) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Payment method must be bank or UPI.',
    );
  }

  const settings = await getWalletSettings();

  // =========================================================
  // NORMALIZE USER INPUT
  // =========================================================

  const accountNumber = type === 'bank'
    ? normalizeAccount(data.accountNumber)
    : null;

  const ifsc = type === 'bank'
    ? normalizeIfsc(data.ifsc || data.ifscCode)
    : null;

  const upiId = type === 'upi'
    ? normalizeUpi(data.upiId)
    : null;

  const submittedName = type === 'bank'
    ? normalizeName(data.accountHolderName)
    : String(data.accountHolderName || '').trim();

  // Fingerprint is based on the submitted bank account + IFSC.
  // These are the same details that Cashfree verifies.
  const methodFingerprint = type === 'bank'
    ? fingerprint(type, accountNumber, ifsc)
    : fingerprint(type, upiId);

  const methods = beneficiaryCollection(uid);

  // =========================================================
  // CHECK EXISTING BENEFICIARY
  // =========================================================

  const duplicateSnap = await methods
    .where('fingerprint', '==', methodFingerprint)
    .limit(1)
    .get();

  if (!duplicateSnap.empty) {
    const existing = duplicateSnap.docs[0];
    const value = existing.data();

    if (
      value.active === true &&
      value.verified === true
    ) {
      return {
        success: true,
        methodId: existing.id,
        beneficiaryId: existing.id,
        accountHolderName: value.accountHolderName || '',
        bankName: value.bankName || null,
        branchName: value.branchName || null,
        alreadyVerified: true,
        verificationFeeCharged: 0,
      };
    }
  }

  // =========================================================
  // CHECK BENEFICIARY LIMIT
  // =========================================================

  const activeSnap = await methods
    .where('active', '==', true)
    .get();

  if (
    activeSnap.size >=
    Number(settings.maxActiveBeneficiaries || 4)
  ) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Maximum ${settings.maxActiveBeneficiaries || 4} active beneficiaries allowed. Delete one before adding another.`,
    );
  }

  // =========================================================
  // RESERVE VERIFICATION FEE
  // =========================================================

  const fee = money(settings.verificationFee);

  const attemptRef = db
    .collection(COLLECTIONS.verificationLogs)
    .doc();

  await reserveVerificationFee({
    uid,
    amount: fee,
    attemptId: attemptRef.id,
    methodType: type,
  });

  // =========================================================
  // VERIFY THROUGH SELECTED PROVIDER
  // =========================================================

  const provider = getVerificationProvider(settings);

  let result;

  try {
    if (type === 'bank') {
      result = await provider.verifyBank({
        accountNumber,
        ifsc,
        accountHolderName: submittedName,
        phone: String(data.phone || '').trim(),
      });
    } else {
      result = await provider.verifyUpi({
        upiId,
      });
    }
  } catch (error) {
    /*
     * Provider was not reachable:
     * release reserved verification fee.
     */
    if (error.providerResponded === false) {
      await releaseVerificationFee({
        uid,
        amount: fee,
        attemptId: attemptRef.id,
        failureReason:
          error.message || 'Verification provider could not be reached.',
      });
    } else {
      /*
       * Provider responded but rejected / failed verification:
       * charge verification fee according to your existing flow.
       */
      await captureVerificationFee({
        uid,
        amount: fee,
        attemptId: attemptRef.id,
        methodType: type,
        provider: provider.name,
        success: false,
        failureReason:
          error.message || 'Verification failed.',
      });
    }

    throw error;
  }

  // =========================================================
  // ACCOUNT MUST BE GENUINE / VALID
  // =========================================================

  if (!result || result.valid !== true) {
    await captureVerificationFee({
      uid,
      amount: fee,
      attemptId: attemptRef.id,
      methodType: type,
      provider:
        result?.provider ||
        provider.name,
      providerReference:
        result?.reference ||
        null,
      success: false,
      failureReason:
        'Provider could not verify details.',
    });

    throw new functions.https.HttpsError(
      'failed-precondition',
      type === 'bank'
        ? 'Bank account could not be verified.'
        : 'UPI ID could not be verified.',
    );
  }

  // =========================================================
  // VERIFIED NAME
  // =========================================================
  //
  // No name matching.
  //
  // If Cashfree returns name_at_bank through:
  // result.accountHolderName
  //
  // that becomes the saved beneficiary name.
  //
  // User-entered name is only the fallback.
  // =========================================================

  const verifiedName = normalizeName(
    result.accountHolderName ||
    submittedName ||
    'Verified UPI User',
  );

  // =========================================================
  // METHOD DOCUMENT
  // =========================================================

  const methodRef = duplicateSnap.empty
    ? methods.doc(methodFingerprint)
    : duplicateSnap.docs[0].ref;

  const existingCreatedAt = !duplicateSnap.empty
    ? duplicateSnap.docs[0].data().createdAt
    : null;

  const payload = {
    type,

    active: true,
    verified: true,

    isDefault:
      duplicateSnap.empty
        ? activeSnap.empty
        : (
            duplicateSnap.docs[0].data().isDefault === true ||
            activeSnap.empty
          ),

    fingerprint:
      methodFingerprint,

    provider:
      result.provider ||
      provider.name,

    providerReference:
      result.reference ||
      null,

    accountHolderName:
      verifiedName,

    verificationCharge:
      fee,

    verificationAttemptId:
      attemptRef.id,

    verifiedAt:
      now(),

    updatedAt:
      now(),

    createdAt:
      existingCreatedAt || now(),
  };

  // =========================================================
  // BANK
  // =========================================================

  if (type === 'bank') {
    /*
     * Cashfree has already confirmed that the bank account is
     * valid at this point.
     *
     * Prefer details returned by Cashfree.
     *
     * Fall back to submitted values only when Cashfree does
     * not return that specific field.
     */

    const verifiedAccountNumber = normalizeAccount(
      result.accountNumber ||
      accountNumber,
    );

    const verifiedIfsc = normalizeIfsc(
      result.ifsc ||
      ifsc,
    );

    payload.accountNumberEncrypted =
      encrypt(verifiedAccountNumber);

    payload.accountNumberMasked =
      maskAccount(verifiedAccountNumber);

    payload.ifsc =
      verifiedIfsc;

    payload.accountHolderName =
      verifiedName;

    payload.bankName =
      String(
        result.bankName || '',
      )
        .trim()
        .slice(0, 100) || null;

    payload.branchName =
      String(
        result.branch ||
        data.branchName ||
        '',
      )
        .trim()
        .slice(0, 80) || null;

    payload.accountStatus =
      String(
        result.accountStatus || 'VALID',
      )
        .trim()
        .toUpperCase();

    payload.verificationUtr =
      result.utr ||
      null;
    } else {
      // =======================================================
      // UPI
      // =======================================================

      payload.upiIdEncrypted =
        encrypt(upiId);

      payload.upiIdMasked =
        maskUpi(upiId);
    }

    // =========================================================
    // SAVE VERIFIED BENEFICIARY
    // =========================================================

    await captureSuccessfulVerificationAndSave({
      uid,
      amount: fee,
      attemptId: attemptRef.id,
      methodType: type,
      provider: result.provider || provider.name,
      providerReference: result.reference || null,
      methodRef,
      methodPayload: payload,
    });

    // =========================================================
    // RETURN RESULT TO FLUTTER
    // =========================================================

    return {
      success: true,

      methodId: methodRef.id,
      beneficiaryId: methodRef.id,

      accountHolderName: verifiedName,

      bankName:
        type === 'bank'
          ? payload.bankName
          : null,

      branchName:
        type === 'bank'
          ? payload.branchName
          : null,

      accountNumberMasked:
        type === 'bank'
          ? payload.accountNumberMasked
          : null,

      ifsc:
        type === 'bank'
          ? payload.ifsc
          : null,

      verified: true,

      provider:
        result.provider ||
        provider.name,

      alreadyVerified: false,

      verificationFeeCharged: fee,
    };
  });

async function calculateWalletAudit(userUid) {
  const ledgers = await db.collection(COLLECTIONS.walletLedger)
    .where('userUid', '==', userUid)
    .get();
  let credits = 0;
  let debits = 0;
  const suspicious = [];

  ledgers.forEach((doc) => {
    const value = doc.data();
    const amount = money(value.amount);
    if (value.direction === 'credit') {
      credits += amount;
      const valid =
        (value.ruleCode === 'referral_first_recharge' && amount === 50) ||
        (value.ruleCode === 'referral_second_recharge' && amount === 40) ||
        (value.ruleCode === 'indirect_referral_first_recharge' && amount === 10);
      if (!valid) {
        suspicious.push({
          ledgerId: doc.id,
          amount,
          reason: 'Invalid referral credit rule or amount.',
        });
      }
    }
    if (value.direction === 'debit') debits += amount;
  });

  return {
    credits: money(credits),
    debits: money(debits),
    balance: money(credits - debits),
    suspicious,
  };
}

async function countMonthlyWithdrawals(userUid) {
  const monthStart = new Date();
  monthStart.setDate(1);
  monthStart.setHours(0, 0, 0, 0);

  const snap = await db.collection(COLLECTIONS.redeemRequests)
    .where('userUid', '==', userUid)
    .where('requestedAt', '>=', Timestamp.fromDate(monthStart))
    .where('status', 'in', [
      'pending',
      'approved',
      'bank_file_generated',
      'bank_processing',
      'completed',
    ])
    .get();
  return snap.size;
}

function securityCheck(code, title, passed, message, severity = 'medium', metadata = {}) {
  return {code, title, passed, message, severity, metadata};
}

async function buildSecurityChecks({uid, amount, method, settings}) {
  const [userDoc, audit, monthlyCount] = await Promise.all([
    db.collection(COLLECTIONS.users).doc(uid).get(),
    calculateWalletAudit(uid),
    countMonthlyWithdrawals(uid),
  ]);

  if (!userDoc.exists) {
    return {
      blocked: true,
      checks: [securityCheck(
        'USER_EXISTS',
        'User exists',
        false,
        'User document not found.',
        'critical',
      )],
    };
  }

  const user = userDoc.data();
  const storedWallet = money(user.walletBalance);
  const available = money(
    user.availableWalletBalance ?? user.walletBalance ?? 0,
  );
  const fraudScore = Number(user.fraudScore || 0);
  const walletStatus = String(user.walletStatus || 'active');
  const checks = [
    securityCheck(
      'MIN_AMOUNT',
      'Minimum amount',
      amount >= settings.minWithdrawAmount,
      `Minimum withdrawal is ₹${settings.minWithdrawAmount}.`,
    ),
    securityCheck(
      'MONTHLY_LIMIT',
      'Monthly withdrawal limit',
      monthlyCount < settings.maxWithdrawalsPerMonth,
      `Used ${monthlyCount}/${settings.maxWithdrawalsPerMonth} withdrawals.`,
      'high',
    ),
    securityCheck(
      'WALLET_NOT_FROZEN',
      'Wallet not frozen',
      walletStatus !== 'frozen',
      `Wallet status: ${walletStatus}.`,
      'critical',
    ),
    securityCheck(
      'FRAUD_SCORE',
      'Fraud score',
      fraudScore < settings.fraudFreezeScore,
      `Fraud score ${fraudScore}; freeze threshold ${settings.fraudFreezeScore}.`,
      'critical',
    ),
    securityCheck(
      'AVAILABLE_BALANCE',
      'Available balance',
      available >= amount,
      `Available ₹${available}; requested ₹${amount}.`,
      'high',
    ),
    securityCheck(
      'WALLET_AUDIT',
      'Wallet ledger audit',
      audit.suspicious.length === 0 &&
        Math.abs(audit.balance - storedWallet) <= 0.01,
      `Ledger ₹${audit.balance}; stored wallet ₹${storedWallet}.`,
      'critical',
      {audit},
    ),
    securityCheck(
      'METHOD_VERIFIED',
      'Beneficiary verified',
      method.active === true && method.verified === true,
      'Beneficiary must be active and verified.',
      'high',
    ),
    securityCheck(
      'UNION_BANK_METHOD',
      'Union Bank-compatible method',
      method.type === 'bank' &&
        !!method.accountNumberEncrypted &&
        /^[A-Z]{4}0[A-Z0-9]{6}$/.test(String(method.ifsc || '')),
      'Union eBiz CSV requires a verified bank account and IFSC.',
      'high',
    ),
  ];

  const blocked = checks.some(
    (item) => item.passed !== true &&
      ['critical', 'high'].includes(item.severity),
  );
  const reviewRequired =
    fraudScore >= settings.reviewScore ||
    checks.some((item) => item.passed !== true);

  return {
    user,
    audit,
    monthlyCount,
    checks,
    blocked,
    reviewRequired,
    fraudScore,
    available,
  };
}

exports.createWithdrawRequest = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const amount = money(data.amount);
  const savedMethodId = String(
    data.savedMethodId || data.beneficiaryId || '',
  ).trim();
  if (!savedMethodId) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'Select a saved verified beneficiary.',
    );
  }

  const methodRef = beneficiaryCollection(uid).doc(savedMethodId);
  const methodDoc = await methodRef.get();
  if (!methodDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Beneficiary not found.');
  }
  const method = methodDoc.data();
  const settings = await getWalletSettings();
  const security = await buildSecurityChecks({uid, amount, method, settings});
  const failed = security.checks.filter((item) => item.passed !== true);
  const autoEligible =
    !security.blocked &&
    !security.reviewRequired &&
    amount <= settings.autoPayoutLimit;
  const status = security.blocked
    ? 'security_failed'
    : autoEligible ? 'approved' : 'pending';
  const requestRef = db.collection(COLLECTIONS.redeemRequests).doc();

  await db.runTransaction(async (transaction) => {
    const currentUserRef = db.collection(COLLECTIONS.users).doc(uid);
    const currentMethodDoc = await transaction.get(methodRef);
    const currentUserDoc = await transaction.get(currentUserRef);
    if (!currentMethodDoc.exists || currentMethodDoc.data().active !== true) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Beneficiary is no longer active.',
      );
    }
    const currentAvailable = money(
      currentUserDoc.data().availableWalletBalance ??
      currentUserDoc.data().walletBalance ??
      0,
    );
    if (!security.blocked && currentAvailable < amount) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Available wallet balance changed. Try again.',
      );
    }

    transaction.set(requestRef, {
      redeemId: `WD-${Date.now()}-${Math.floor(1000 + Math.random() * 9000)}`,
      userUid: uid,
      amount,
      savedMethodId,
      beneficiaryId: savedMethodId,
      paymentMethod: method.type,
      accountHolderName: method.accountHolderName,
      accountNumberEncrypted: method.accountNumberEncrypted || null,
      accountNumberMasked: method.accountNumberMasked || null,
      ifscCode: method.ifsc || null,
      upiIdMasked: method.upiIdMasked || null,
      verification: {
        verified: method.verified === true,
        provider: method.provider || null,
        providerReference: method.providerReference || null,
        verifiedAt: method.verifiedAt || null,
      },
      securityChecks: security.checks,
      failedSecurityChecks: failed.map((item) => item.code),
      securitySummary: failed.length
        ? failed.map((item) => item.message).join(' | ')
        : 'All security checks passed.',
      fraudScoreAtRequest: security.fraudScore || 0,
      approvalMode: security.blocked
        ? 'blocked_by_security'
        : autoEligible ? 'automatic_security_passed' : 'manual_review',
      status,
      lockedAmount: security.blocked ? 0 : amount,
      requestedAt: now(),
      updatedAt: now(),
      remarks: security.blocked
        ? `Blocked: ${failed.map((item) => item.message).join(' | ')}`
        : autoEligible
          ? 'Auto-approved and ready for Union Bank file.'
          : 'Waiting for admin review.',
    });

    if (!security.blocked) {
      transaction.update(currentUserRef, {
        availableWalletBalance: FieldValue.increment(-amount),
        lockedWalletBalance: FieldValue.increment(amount),
        updatedAt: now(),
      });
    } else {
      transaction.set(db.collection(COLLECTIONS.fraudLogs).doc(), {
        userUid: uid,
        redeemRequestId: requestRef.id,
        amount,
        reason: 'Withdrawal blocked by security checks.',
        severity: failed.some((item) => item.severity === 'critical')
          ? 'critical'
          : 'high',
        metadata: {failedChecks: failed},
        createdAt: now(),
      });
    }

    transaction.update(methodRef, {
      lastUsedAt: now(),
      useCount: FieldValue.increment(1),
      updatedAt: now(),
    });
  });

  return {
    success: !security.blocked,
    requestId: requestRef.id,
    status,
    approvalMode: security.blocked
      ? 'blocked_by_security'
      : autoEligible ? 'automatic_security_passed' : 'manual_review',
    securityChecks: security.checks,
    message: security.blocked
      ? 'Request recorded but blocked for admin review.'
      : 'Withdrawal request recorded.',
  };
});

exports.adminApproveBulkWithdraw = functions.https.onCall(async (data, context) => {
  const adminUid = requireAdmin(context);
  const requestId = String(data.requestId || '').trim();
  const requestRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);

  await db.runTransaction(async (transaction) => {
    const doc = await transaction.get(requestRef);
    if (!doc.exists) {
      throw new functions.https.HttpsError('not-found', 'Request not found.');
    }
    const request = doc.data();
    if (request.status !== 'pending') {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Cannot approve request with status ${request.status}.`,
      );
    }
    if ((request.failedSecurityChecks || []).length) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Security checks failed: ${request.failedSecurityChecks.join(', ')}.`,
      );
    }
    transaction.update(requestRef, {
      status: 'approved',
      approvalMode: 'manual_security_passed',
      approvedBy: adminUid,
      approvedAt: now(),
      updatedAt: now(),
      remarks: String(data.remarks || 'Approved by admin.'),
    });
  });

  return {success: true};
});

exports.adminRejectBulkWithdraw = functions.https.onCall(async (data, context) => {
  const adminUid = requireAdmin(context);
  const requestId = String(data.requestId || '').trim();
  const requestRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);

  await db.runTransaction(async (transaction) => {
    const doc = await transaction.get(requestRef);
    if (!doc.exists) {
      throw new functions.https.HttpsError('not-found', 'Request not found.');
    }
    const request = doc.data();
    if (['completed', 'rejected', 'failed'].includes(request.status)) return;
    const locked = money(request.lockedAmount || 0);
    if (locked > 0) {
      transaction.update(db.collection(COLLECTIONS.users).doc(request.userUid), {
        availableWalletBalance: FieldValue.increment(locked),
        lockedWalletBalance: FieldValue.increment(-locked),
        updatedAt: now(),
      });
    }
    transaction.update(requestRef, {
      status: 'rejected',
      lockedAmount: 0,
      processedBy: adminUid,
      processedAt: now(),
      updatedAt: now(),
      remarks: String(data.remarks || 'Rejected by admin.'),
    });
  });

  return {success: true};
});

exports.adminGenerateUnionBulkFile = functions.https.onCall(async (data, context) => {
  const adminUid = requireAdmin(context);
  const settings = await getWalletSettings();
  const limit = Math.min(
    Math.max(Number(data.limit || settings.unionCsvMaxRows || 2000), 1),
    2000,
  );
  const snap = await db.collection(COLLECTIONS.redeemRequests)
    .where('status', '==', 'approved')
    .where('paymentMethod', '==', 'bank')
    .orderBy('requestedAt', 'asc')
    .limit(limit)
    .get();

  if (snap.empty) {
    return {success: false, message: 'No approved bank withdrawals.'};
  }

  const rows = [[
    'BeneficiaryName',
    'BeneficiaryAccountNo',
    'BeneficiaryBankIFSCCode',
    'PaymentAmount',
    'Remarks',
  ].join(',')];
  const requestIds = [];
  const invalid = [];
  let totalAmount = 0;

  for (const doc of snap.docs) {
    const request = doc.data();
    const failed = Array.isArray(request.failedSecurityChecks)
      ? request.failedSecurityChecks
      : [];
    try {
      if (failed.length) throw new Error(`Failed checks: ${failed.join(', ')}`);
      const accountNumber = decrypt(request.accountNumberEncrypted);
      const ifsc = normalizeIfsc(request.ifscCode);
      const name = normalizeName(request.accountHolderName);
      const amount = money(request.amount);
      if (amount <= 0) throw new Error('Invalid amount.');

      rows.push([
        csvField(name, 80),
        csvField(accountNumber, 24),
        csvField(ifsc, 11),
        amount.toFixed(2),
        csvField(request.redeemId || doc.id, 100),
      ].join(','));
      requestIds.push(doc.id);
      totalAmount += amount;
    } catch (error) {
      invalid.push({requestId: doc.id, reason: error.message});
    }
  }

  if (!requestIds.length) {
    return {
      success: false,
      message: 'Approved requests exist, but none passed export validation.',
      invalid,
    };
  }

  const batchRef = db.collection(COLLECTIONS.payoutBatches)
    .doc(`UBI-${Date.now()}`);
  const fileName = `${batchRef.id}.csv`;
  const csv = `\uFEFF${rows.join('\r\n')}\r\n`;
  const batch = db.batch();
  batch.set(batchRef, {
    bank: 'union_bank_of_india',
    format: 'union_ebiz_five_column_csv',
    status: 'file_generated',
    fileName,
    count: requestIds.length,
    totalAmount: money(totalAmount),
    requestIds,
    invalidSkipped: invalid,
    generatedAt: now(),
    generatedBy: adminUid,
  });
  requestIds.forEach((requestId) => {
    batch.update(db.collection(COLLECTIONS.redeemRequests).doc(requestId), {
      status: 'bank_file_generated',
      payoutBatchId: batchRef.id,
      bankFileName: fileName,
      bankFileGeneratedAt: now(),
      updatedAt: now(),
    });
  });
  await batch.commit();

  return {
    success: true,
    batchId: batchRef.id,
    fileName,
    csv,
    count: requestIds.length,
    totalAmount: money(totalAmount),
    invalidSkipped: invalid,
  };
});

function parseCsvLine(line) {
  const values = [];
  let current = '';
  let quoted = false;
  for (let index = 0; index < line.length; index++) {
    const character = line[index];
    if (character === '"') {
      if (quoted && line[index + 1] === '"') {
        current += '"';
        index++;
      } else {
        quoted = !quoted;
      }
    } else if (character === ',' && !quoted) {
      values.push(current.trim());
      current = '';
    } else {
      current += character;
    }
  }
  values.push(current.trim());
  return values;
}

function normalizedHeader(value) {
  return String(value || '').replace(/[^a-z0-9]/gi, '').toLowerCase();
}

function firstColumn(headers, aliases) {
  for (const alias of aliases) {
    const index = headers.indexOf(normalizedHeader(alias));
    if (index >= 0) return index;
  }
  return -1;
}

function parseBankReply(csvText) {
  const lines = String(csvText || '')
    .replace(/^\uFEFF/, '')
    .split(/\r?\n/)
    .filter((line) => line.trim());
  if (lines.length < 2) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Bank reply CSV is empty or has no data rows.',
    );
  }

  const headers = parseCsvLine(lines[0]).map(normalizedHeader);
  const referenceIndex = firstColumn(headers, [
    'remarks',
    'reference',
    'clientReference',
    'customerReference',
    'redeemId',
  ]);
  const statusIndex = firstColumn(headers, [
    'status',
    'transactionStatus',
    'paymentStatus',
  ]);
  const utrIndex = firstColumn(headers, ['utr', 'utrNumber', 'bankReference']);
  const reasonIndex = firstColumn(headers, [
    'reason',
    'failureReason',
    'responseMessage',
    'remarksDescription',
  ]);

  if (referenceIndex < 0 || statusIndex < 0) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Reply file must contain a reference/remarks column and a status column.',
    );
  }

  return lines.slice(1).map((line) => {
    const columns = parseCsvLine(line);
    return {
      reference: columns[referenceIndex] || '',
      status: String(columns[statusIndex] || '').trim().toUpperCase(),
      utr: utrIndex >= 0 ? columns[utrIndex] || '' : '',
      reason: reasonIndex >= 0 ? columns[reasonIndex] || '' : '',
      raw: columns,
    };
  }).filter((record) => record.reference);
}

function withdrawDebitLedgerId(uid, requestId) {
  return `${uid}_${requestId}_withdraw_debit`;
}

async function markPayoutCompleted(transaction, requestRef, requestDoc, utr, raw) {
  const request = requestDoc.data();
  const ledgerRef = db.collection(COLLECTIONS.walletLedger)
    .doc(withdrawDebitLedgerId(request.userUid, requestRef.id));
  const ledgerDoc = await transaction.get(ledgerRef);
  if (!ledgerDoc.exists) {
    transaction.set(ledgerRef, {
      userUid: request.userUid,
      direction: 'debit',
      type: 'withdrawal',
      ruleCode: 'union_bank_bulk_withdrawal',
      amount: money(request.amount),
      redeemRequestId: requestRef.id,
      payoutBatchId: request.payoutBatchId || null,
      transactionId: utr || null,
      status: 'posted',
      createdAt: now(),
    });
    transaction.update(db.collection(COLLECTIONS.users).doc(request.userUid), {
      walletBalance: FieldValue.increment(-money(request.amount)),
      lockedWalletBalance: FieldValue.increment(
        -money(request.lockedAmount || request.amount),
      ),
      totalWithdrawn: FieldValue.increment(money(request.amount)),
      updatedAt: now(),
    });
  }
  transaction.update(requestRef, {
    status: 'completed',
    transactionId: utr || null,
    bankResponseRaw: raw,
    processedAt: now(),
    updatedAt: now(),
    lockedAmount: 0,
    remarks: 'Completed from Union Bank reply file.',
  });
}

async function markPayoutFailed(transaction, requestRef, requestDoc, reason, raw) {
  const request = requestDoc.data();
  const locked = money(request.lockedAmount || request.amount || 0);
  if (locked > 0) {
    transaction.update(db.collection(COLLECTIONS.users).doc(request.userUid), {
      availableWalletBalance: FieldValue.increment(locked),
      lockedWalletBalance: FieldValue.increment(-locked),
      updatedAt: now(),
    });
  }
  transaction.update(requestRef, {
    status: 'failed',
    lockedAmount: 0,
    bankResponseRaw: raw,
    failureReason: reason || 'Bank marked transaction failed.',
    processedAt: now(),
    updatedAt: now(),
    remarks: reason || 'Bank marked transaction failed; amount unlocked.',
  });
}

exports.adminImportUnionBankReply = functions.https.onCall(async (data, context) => {
  const adminUid = requireAdmin(context);
  const batchId = String(data.batchId || '').trim();
  const records = parseBankReply(data.csvText);
  const batchDoc = await db.collection(COLLECTIONS.payoutBatches).doc(batchId).get();
  if (!batchDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Payout batch not found.');
  }

  const requests = await db.collection(COLLECTIONS.redeemRequests)
    .where('payoutBatchId', '==', batchId)
    .get();
  const byReference = new Map();
  requests.docs.forEach((doc) => {
    byReference.set(String(doc.data().redeemId || ''), doc.ref);
    byReference.set(doc.id, doc.ref);
  });

  let completed = 0;
  let failed = 0;
  let processing = 0;
  const unmatched = [];

  for (const record of records) {
    const requestRef = byReference.get(record.reference);
    if (!requestRef) {
      unmatched.push(record.reference);
      continue;
    }

    await db.runTransaction(async (transaction) => {
      const requestDoc = await transaction.get(requestRef);
      if (!requestDoc.exists || requestDoc.data().status === 'completed') return;

      if (['SUCCESS', 'COMPLETED', 'PAID', 'PROCESSED'].includes(record.status)) {
        await markPayoutCompleted(
          transaction,
          requestRef,
          requestDoc,
          record.utr,
          record.raw,
        );
        completed++;
      } else if ([
        'FAILED',
        'REJECTED',
        'RETURNED',
        'REVERSED',
        'CANCELLED',
        'CANCELED',
      ].includes(record.status)) {
        await markPayoutFailed(
          transaction,
          requestRef,
          requestDoc,
          record.reason,
          record.raw,
        );
        failed++;
      } else {
        transaction.update(requestRef, {
          status: 'bank_processing',
          bankResponseRaw: record.raw,
          updatedAt: now(),
          remarks: `Bank status: ${record.status || 'PROCESSING'}.`,
        });
        processing++;
      }
    });
  }

  await batchDoc.ref.set({
    status: failed || processing || unmatched.length
      ? 'partially_reconciled'
      : 'reconciled',
    completed,
    failed,
    processing,
    unmatched,
    importedAt: now(),
    importedBy: adminUid,
  }, {merge: true});

  return {success: true, completed, failed, processing, unmatched};
});

exports.adminGetBeneficiarySummary = functions.https.onCall(async (_, context) => {
  requireAdmin(context);
  const snap = await db.collectionGroup('payoutMethods').get();
  let active = 0;
  let verified = 0;
  let disabled = 0;
  const providers = {};

  snap.docs.forEach((doc) => {
    const value = doc.data();
    if (value.active === true) active++;
    else disabled++;
    if (value.verified === true) verified++;
    const provider = String(value.provider || 'unknown');
    providers[provider] = (providers[provider] || 0) + 1;
  });

  const verificationLogs = await db.collection(COLLECTIONS.verificationLogs)
    .orderBy('createdAt', 'desc')
    .limit(500)
    .get();
  let feesCollected = 0;
  let failedVerifications = 0;
  verificationLogs.docs.forEach((doc) => {
    const value = doc.data();
    if (['verified', 'provider_rejected'].includes(value.state)) {
      feesCollected += money(value.amount);
    }
    if (value.success === false) failedVerifications++;
  });

  return {
    success: true,
    total: snap.size,
    active,
    verified,
    disabled,
    providers,
    feesCollected: money(feesCollected),
    failedVerifications,
  };
});

exports.adminMigrateLegacyPayoutMethods = functions.https.onCall(
  async (data, context) => {
    requireAdmin(context);
    const dryRun = data?.dryRun !== false;
    const limit = Math.min(Math.max(Number(data?.limit || 200), 1), 500);
    let query = db.collectionGroup('payoutMethods')
      .orderBy(admin.firestore.FieldPath.documentId())
      .limit(limit);
    if (data?.cursor) {
      query = query.startAfter(String(data.cursor));
    }
    const snap = await query.get();
    let eligible = 0;
    let migrated = 0;
    const skipped = [];

    for (const doc of snap.docs) {
      const value = doc.data();
      if (value.accountNumberEncrypted || value.upiIdEncrypted) continue;
      const uid = doc.ref.parent.parent?.id;
      if (!uid) {
        skipped.push({methodId: doc.id, reason: 'Could not resolve user.'});
        continue;
      }

      try {
        const type = String(value.type || '').toLowerCase();
        const update = {
          migratedAt: now(),
          updatedAt: now(),
        };
        if (type === 'bank') {
          const account = normalizeAccount(value.accountNumber);
          const ifsc = normalizeIfsc(value.ifsc);
          update.accountNumberEncrypted = encrypt(account);
          update.accountNumberMasked = maskAccount(account);
          update.fingerprint = fingerprint('bank', account, ifsc);
          update.accountNumber = FieldValue.delete();
        } else if (type === 'upi') {
          const upi = normalizeUpi(value.upiId);
          update.upiIdEncrypted = encrypt(upi);
          update.upiIdMasked = maskUpi(upi);
          update.fingerprint = fingerprint('upi', upi);
          update.upiId = FieldValue.delete();
        } else {
          throw new Error('Unsupported legacy method type.');
        }
        eligible++;
        if (!dryRun) {
          await doc.ref.update(update);
          migrated++;
        }
      } catch (error) {
        skipped.push({methodId: doc.id, userUid: uid, reason: error.message});
      }
    }

    return {
      success: true,
      dryRun,
      scanned: snap.size,
      eligible,
      migrated,
      skipped,
      nextCursor: snap.empty ? null : snap.docs[snap.docs.length - 1].ref.path,
      hasMore: snap.size === limit,
    };
  },
);
