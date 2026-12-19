'use strict';
const {name: APP_NAME} = require('./app_branding.json');

const functions = require('firebase-functions');
const admin = require('firebase-admin');

const {
  decrypt,
  encrypt,
  fingerprint,
  maskAccount,
  maskUpi,
} = require('./payments/security/accountSecurity');
const policy = require('./union_policy');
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
  payoutProvider: 'union_bank_bulk',
  minWithdrawAmount: 100,
  autoPayoutLimit: 500,
  maxWithdrawalsPerMonth: 3,
  maxActiveBeneficiaries: 4,
  verificationFee: 2,
  verificationProvider: 'union_bank_manual',
  //verificationProvider: 'cashfree',
  fraudFreezeScore: 100,
  reviewScore: 60,
  unionCsvMaxRows: 2000,
  // Bank charges: used ONLY to reconcile the actual debit from Union Bank.
  unionBankActualChargeSlabs: [
    {
      minAmount: 0,
      maxAmount: 1000,
      charge: 2.50,
    },
    {
      minAmount: 1000.01,
      maxAmount: 5000,
      charge: 5.00,
    },
    {
      minAmount: 5000.01,
      maxAmount: 10000,
      charge: 7.50,
    },
    {
      minAmount: 10000.01,
      maxAmount: 25000,
      charge: 10.00,
    },
    {
      minAmount: 25000.01,
      maxAmount: 50000,
      charge: 15.00,
    },
    {
      minAmount: 50000.01,
      maxAmount: 100000,
      charge: 20.00,
    },
  ],
  // User charges: ShopFinder's own payout fee, independent from bank charges.
  userPayoutChargeSlabs: [
    {
      minAmount: 0,
      maxAmount: 500,
      charge: 5.00,
    },
    {
      minAmount: 500.01,
      maxAmount: 1000,
      charge: 10.00,
    },
    {
      minAmount: 1000.01,
      maxAmount: 5000,
      charge: 20.00,
    },
    {
      minAmount: 5000.01,
      maxAmount: 10000,
      charge: 30.00,
    },
    {
      minAmount: 10000.01,
      maxAmount: 25000,
      charge: 40.00,
    },
    {
      minAmount: 25000.01,
      maxAmount: 50000,
      charge: 50.00,
    },
    {
      minAmount: 50000.01,
      maxAmount: 100000,
      charge: 75.00,
    },
  ],
});

function money(value) {
  const number = Number(value || 0);
  return Math.round(number * 100) / 100;
}

function chargeFromSlabs(amount, slabs, label) {
  const value = money(amount);
  const list = Array.isArray(slabs) ? slabs : [];
  const slab = list.find((item) => {
    const min = Number(item?.minAmount ?? 0);
    const max = Number(item?.maxAmount ?? Number.MAX_SAFE_INTEGER);
    return value >= min && value <= max;
  });

  if (!slab) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      `${label} charge slab is not configured for ₹${value.toFixed(2)}.`,
    );
  }

  return money(slab.charge);
}

function getUnionBankActualCharge(amount, settings) {
  return chargeFromSlabs(
    amount,
    settings.unionBankActualChargeSlabs,
    'Union Bank actual',
  );
}

function getUserPayoutCharge(amount, settings) {
  const slabs = Array.isArray(settings.userPayoutChargeSlabs)
    ? settings.userPayoutChargeSlabs
    : [];
  if (!slabs.length) return money(settings.userPayoutCharge || 0);
  return chargeFromSlabs(amount, slabs, 'User payout');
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
  if (!policy.configured(doc.data())) throw new functions.https.HttpsError('failed-precondition','Check Union Bank settings.');
  return {...DEFAULT_SETTINGS,...doc.data()};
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

exports.savePayoutMethod = functions.https.onCall(async (data, context) => {
  requireAuth(context);
  if (String(data?.paymentMethod || data?.type || '').toLowerCase() !== 'bank')
    throw new functions.https.HttpsError('invalid-argument','Only bank accounts are supported.');
  return require('./union_bank_verification').queuePayoutMethod(data,context);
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
      'payout_initiating',
      'payout_processing',
      'payout_uncertain',
      'payout_configuration_error',
      'payout_provider_error',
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

async function buildSecurityChecks({uid, amount, requestedAmount = amount, method, settings}) {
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
      requestedAmount >= settings.minWithdrawAmount,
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
      'PAYOUT_METHOD',
      'Union Bank beneficiary',
      method.type === 'bank' && !!method.accountNumberEncrypted &&
        /^[A-Z]{4}0[A-Z0-9]{6}$/.test(String(method.ifsc || '')),
      'Select a verified bank account.',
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
  const userPayoutCharge = getUserPayoutCharge(amount, settings);
  const totalUserDebit = money(amount + userPayoutCharge);
  const security = await buildSecurityChecks({
    uid,
    amount: totalUserDebit,
    requestedAmount: amount,
    method,
    settings,
  });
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
    if (!policy.validMethod(currentMethodDoc.data()) || !methodDoc.updateTime.isEqual(currentMethodDoc.updateTime)) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Beneficiary changed. Refresh and try again.',
      );
    }
    const currentAvailable = money(
      currentUserDoc.data().availableWalletBalance ??
      currentUserDoc.data().walletBalance ??
      0,
    );
    if (!security.blocked && currentAvailable < totalUserDebit) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Available wallet balance changed. Try again.',
      );
    }

    transaction.set(requestRef, {
      redeemId: `WD-${Date.now()}-${Math.floor(1000 + Math.random() * 9000)}`,
      userUid: uid,
      amount,
      userPayoutCharge,
      totalUserDebit,
      savedMethodId,
      beneficiaryId: savedMethodId,
      paymentMethod: method.type,
      payoutProvider: 'union_bank_bulk',
      accountHolderName: method.accountHolderName,
      accountNumberEncrypted: method.accountNumberEncrypted || null,
      accountNumberMasked: method.accountNumberMasked || null,
      ifscCode: method.ifsc || null,
      upiIdEncrypted: method.upiIdEncrypted || null,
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
      lockedAmount: security.blocked ? 0 : totalUserDebit,
      requestedAt: now(),
      updatedAt: now(),
      remarks: security.blocked
        ? `Blocked: ${failed.map((item) => item.message).join(' | ')}`
        : autoEligible
          ? 'Auto-approved and ready for Union Bank batch export.'
          : 'Waiting for admin review.',
    });

    if (!security.blocked) {
      transaction.update(currentUserRef, {
        availableWalletBalance: FieldValue.increment(-totalUserDebit),
        lockedWalletBalance: FieldValue.increment(totalUserDebit),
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
      : autoEligible
        ? 'Withdrawal approved. Bank transfer is being initiated.'
        : 'Withdrawal request submitted for admin review.',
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
    if (request.status !== 'pending' || !policy.exportable(request)) {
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
      remarks: String(data.remarks || 'Approved for Union Bank transfer.'),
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
    if (!policy.exportable(request) || !['pending','approved','security_failed'].includes(request.status))
      throw new functions.https.HttpsError('failed-precondition','Reconcile with the bank before releasing funds.');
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
  // Each batch adds one metadata doc plus one write per payout.
  // Firestore batches cannot exceed 500 writes; generate successive files.
  const limit = Math.min(
    Math.max(Number(data.limit || settings.unionCsvMaxRows || 400), 1),
    400,
  );
  const snap = await db.collection(COLLECTIONS.redeemRequests)
    .where('status', '==', 'approved')
    .where('paymentMethod', '==', 'bank')
    .where('payoutProvider','==','union_bank_bulk')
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
    if (!policy.exportable(request)) throw new functions.https.HttpsError('failed-precondition','Review conflicting payout references.');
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
  const versions = new Map(snap.docs.map(d=>[d.id,d.updateTime]));
  batch.create(batchRef, {
    bank: 'union_bank_of_india',
    format: 'union_ebiz_five_column_csv',
    status: 'file_generated',
    fileName,
    lookupSuffix: batchRef.id.slice(-5),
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
    }, {lastUpdateTime: versions.get(requestId)});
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

async function markPayoutCompleted(
  transaction,
  requestRef,
  requestDoc,
  transactionId,
  raw,
  options = {},
) {
  const request = requestDoc.data();
  const withdrawalAmount = money(request.amount);
  const userPayoutCharge = money(request.userPayoutCharge || 0);
  const totalUserDebit = money(
    request.totalUserDebit || withdrawalAmount + userPayoutCharge,
  );
  const lockedAmount = money(request.lockedAmount || totalUserDebit);

  const withdrawalLedgerRef = db.collection(COLLECTIONS.walletLedger)
    .doc(withdrawDebitLedgerId(request.userUid, requestRef.id));
  const chargeLedgerRef = db.collection(COLLECTIONS.walletLedger)
    .doc(`${request.userUid}_${requestRef.id}_payout_charge`);

  const withdrawalLedgerDoc = await transaction.get(withdrawalLedgerRef);
  const chargeLedgerDoc = userPayoutCharge > 0
    ? await transaction.get(chargeLedgerRef)
    : null;

  const postWithdrawal = !withdrawalLedgerDoc.exists;
  const postCharge = userPayoutCharge > 0 && !chargeLedgerDoc?.exists;

  if (postWithdrawal) {
    transaction.set(withdrawalLedgerRef, {
      userUid: request.userUid,
      direction: 'debit',
      type: 'withdrawal',
      ruleCode: 'union_bank_bulk_withdrawal',
      amount: withdrawalAmount,
      redeemRequestId: requestRef.id,
      payoutBatchId: request.payoutBatchId || null,
      transactionId: transactionId || null,
      bankBulkPaymentId: options.bankBulkPaymentId || null,
      status: 'posted',
      createdAt: now(),
    });
  }

  if (postCharge) {
    transaction.set(chargeLedgerRef, {
      userUid: request.userUid,
      direction: 'debit',
      type: 'payout_charge',
      ruleCode: 'user_payout_charge',
      amount: userPayoutCharge,
      withdrawalAmount,
      redeemRequestId: requestRef.id,
      payoutBatchId: request.payoutBatchId || null,
      transactionId: transactionId || null,
      bankBulkPaymentId: options.bankBulkPaymentId || null,
      status: 'posted',
      createdAt: now(),
    });
  }

  if (postWithdrawal || postCharge) {
    const walletDebit = money(
      (postWithdrawal ? withdrawalAmount : 0) +
      (postCharge ? userPayoutCharge : 0),
    );

    transaction.update(db.collection(COLLECTIONS.users).doc(request.userUid), {
      walletBalance: FieldValue.increment(-walletDebit),
      lockedWalletBalance: FieldValue.increment(
        postWithdrawal || postCharge ? -lockedAmount : 0,
      ),
      totalWithdrawn: FieldValue.increment(
        postWithdrawal ? withdrawalAmount : 0,
      ),
      totalPayoutCharges: FieldValue.increment(
        postCharge ? userPayoutCharge : 0,
      ),
      updatedAt: now(),
    });
  }

  const notificationRef = db.collection(COLLECTIONS.users)
    .doc(request.userUid)
    .collection('notifications')
    .doc(`payout_completed_${requestRef.id}`);

  transaction.set(notificationRef, {
    userUid: request.userUid,
    type: 'payout_completed',
    title: 'Payment transferred',
    message: `Your withdrawal of ₹${withdrawalAmount.toFixed(2)} has been transferred successfully.`,
    amount: withdrawalAmount,
    redeemRequestId: requestRef.id,
    redeemId: request.redeemId || null,
    transactionId: transactionId || null,
    isRead: false,
    createdAt: now(),
    updatedAt: now(),
  }, {merge: true});

  transaction.update(requestRef, {
    status: 'completed',
    transactionId: transactionId || null,
    bankBulkPaymentId: options.bankBulkPaymentId || null,
    bankActualCharge: options.bankActualCharge ?? request.bankActualCharge ?? null,
    bankResponseRaw: raw,
    payoutConfirmationMode:
      options.payoutConfirmationMode || request.payoutConfirmationMode || 'bank_reply_file',
    processedBy: options.processedBy || request.processedBy || null,
    processedAt: now(),
    updatedAt: now(),
    lockedAmount: 0,
    remarks: options.remarks || 'Completed from Union Bank reply file.',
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

exports.adminMarkUnionBatchPaid = functions.https.onCall(async (data, context) => {
  const adminUid = requireAdmin(context);
  const batchId = String(data.batchId || '').trim();
  const bankBulkPaymentId = String(data.bankBulkPaymentId || '').trim();
  const actualBankDebit = money(data.actualBankDebit);
  const confirmed = data.confirmed === true;

  if (!batchId) {
    throw new functions.https.HttpsError('invalid-argument', 'Batch ID is required.');
  }
  if (!bankBulkPaymentId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Bank bulk payment ID is required.',
    );
  }
  if (!confirmed) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'Confirm that every payout in this CSV batch was paid successfully.',
    );
  }
  if (actualBankDebit <= 0) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Enter the total amount actually debited by the bank.',
    );
  }

  const settings = await getWalletSettings();
  const batchRef = db.collection(COLLECTIONS.payoutBatches).doc(batchId);
  const batchDoc = await batchRef.get();
  if (!batchDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Payout batch not found.');
  }

  const batch = batchDoc.data();
  const requestIds = Array.isArray(batch.requestIds) ? batch.requestIds : [];
  if (!requestIds.length) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'This batch has no withdrawal requests.',
    );
  }

  if (batch.status === 'completed') {
    return {
      success: true,
      alreadyCompleted: true,
      batchId,
      bankBulkPaymentId: batch.bankBulkPaymentId || bankBulkPaymentId,
      payoutTotal: money(batch.payoutTotal ?? batch.totalAmount ?? 0),
      bankActualCharges: money(batch.bankActualCharges || 0),
      totalBankDebit: money(batch.totalBankDebit || 0),
      completedCount: Number(batch.completedCount || requestIds.length),
      message: 'Batch was already completed.',
    };
  }

  const requestDocs = [];
  let payoutTotal = 0;
  let bankActualCharges = 0;

  for (const requestId of requestIds) {
    const requestRef = db.collection(COLLECTIONS.redeemRequests)
      .doc(String(requestId));
    const requestDoc = await requestRef.get();
    if (!requestDoc.exists) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Withdrawal request ${requestId} does not exist.`,
      );
    }

    const request = requestDoc.data();
    if (String(request.payoutBatchId || '') !== batchId) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Request ${requestId} does not belong to batch ${batchId}.`,
      );
    }

    if (!['bank_file_generated', 'bank_processing', 'completed'].includes(request.status)) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Request ${requestId} cannot be completed from status ${request.status}.`,
      );
    }

    const amount = money(request.amount);
    const bankActualCharge = getUnionBankActualCharge(amount, settings);
    payoutTotal = money(payoutTotal + amount);
    bankActualCharges = money(bankActualCharges + bankActualCharge);

    requestDocs.push({
      ref: requestRef,
      doc: requestDoc,
      amount,
      bankActualCharge,
    });
  }

  const expectedBankDebit = money(payoutTotal + bankActualCharges);
  if (Math.abs(actualBankDebit - expectedBankDebit) > 0.01) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      `Bank debit mismatch. Payout total ₹${payoutTotal.toFixed(2)} + ` +
      `Union Bank charges ₹${bankActualCharges.toFixed(2)} = ` +
      `₹${expectedBankDebit.toFixed(2)}, but admin entered ` +
      `₹${actualBankDebit.toFixed(2)}.`,
    );
  }

  let newlyCompleted = 0;
  let alreadyCompleted = 0;

  for (const item of requestDocs) {
    await db.runTransaction(async (transaction) => {
      const freshDoc = await transaction.get(item.ref);
      if (!freshDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'Withdrawal request not found.');
      }
      const request = freshDoc.data();
      if (request.status === 'completed') {
        alreadyCompleted++;
        return;
      }
      if (!['bank_file_generated', 'bank_processing'].includes(request.status)) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Request ${item.ref.id} changed to status ${request.status}.`,
        );
      }

      await markPayoutCompleted(
        transaction,
        item.ref,
        freshDoc,
        bankBulkPaymentId,
        {
          source: 'manual_batch_confirmation',
          batchId,
          bankBulkPaymentId,
          actualBankDebit,
        },
        {
          bankBulkPaymentId,
          bankActualCharge: item.bankActualCharge,
          payoutConfirmationMode: 'manual_batch_confirmation',
          processedBy: adminUid,
          remarks:
            `Paid through Union Bank bulk batch ${bankBulkPaymentId}. ` +
            `Bank actual charge ₹${item.bankActualCharge.toFixed(2)}; ` +
            `user payout charge ₹${money(request.userPayoutCharge || 0).toFixed(2)}.`,
        },
      );
      newlyCompleted++;
    });
  }

  await batchRef.set({
    status: 'completed',
    bankBulkPaymentId,
    payoutTotal: money(payoutTotal),
    bankActualCharges: money(bankActualCharges),
    totalBankDebit: money(actualBankDebit),
    expectedBankDebit,
    completedCount: newlyCompleted + alreadyCompleted,
    newlyCompleted,
    alreadyCompleted,
    manuallyConfirmed: true,
    manuallyConfirmedBy: adminUid,
    manuallyConfirmedAt: now(),
    updatedAt: now(),
  }, {merge: true});

  return {
    success: true,
    batchId,
    bankBulkPaymentId,
    payoutTotal: money(payoutTotal),
    bankActualCharges: money(bankActualCharges),
    expectedBankDebit,
    totalBankDebit: money(actualBankDebit),
    newlyCompleted,
    alreadyCompleted,
    completedCount: newlyCompleted + alreadyCompleted,
    message: `${newlyCompleted} payout(s) marked completed.`,
  };
});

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

  // Strict file isolation: an incorrect upload must not settle even one
  // withdrawal in an unrelated or partially matching batch.
  const outsideBatch = records.filter((record) => !byReference.has(record.reference));
  if (outsideBatch.length) {
    throw new functions.https.HttpsError('failed-precondition',
      `Bank reply contains ${outsideBatch.length} references not in the selected file ${batchId}: ` +
      outsideBatch.slice(0, 5).map((r) => r.reference).join(', '));
  }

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

  const refreshed = await db.collection(COLLECTIONS.redeemRequests)
    .where('payoutBatchId', '==', batchId).get();
  const remaining = refreshed.docs.filter((doc) =>
    !['completed', 'failed'].includes(doc.data().status)).length;
  await batchDoc.ref.set({
    status: remaining ? 'partially_reconciled' : 'reconciled',
    completed,
    failed,
    processing,
    remaining,
    unmatched,
    importedAt: now(),
    importedBy: adminUid,
  }, {merge: true});

  return {success: true, completed, failed, processing, remaining, unmatched};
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


/**
 * Sends a mobile push after an in-app notification has been committed.
 * The Firestore notification document remains the source of truth.
 */
exports.sendPushForUserNotification = functions.firestore
  .document('users/{userUid}/notifications/{notificationId}')
  .onCreate(async (snapshot, context) => {
    const notification = snapshot.data() || {};
    const userUid = context.params.userUid;
    const userRef = db.collection(COLLECTIONS.users).doc(userUid);
    const tokenSnapshot = await userRef.collection('fcmTokens').get();
    const tokenDocuments = new Map();
    tokenSnapshot.docs.forEach((document) => {
      const token = document.data()?.token;
      if (typeof token === 'string' && token.trim().length > 0) {
        if (!tokenDocuments.has(token)) tokenDocuments.set(token, []);
        tokenDocuments.get(token).push(document.ref);
      }
    });
    const tokens = Array.from(tokenDocuments.keys());

    if (tokens.length === 0) {
      console.log('No FCM tokens registered.', {userUid});
      return null;
    }

    const title = String(notification.title || APP_NAME);
    const body = String(notification.message || 'You have a new notification.');
    const data = {
      type: String(notification.type || 'general'),
      notificationId: context.params.notificationId,
      route: String(notification.route || (String(notification.type || '').startsWith('shop_') ? 'shop_details' : 'notifications')),
      buttons: JSON.stringify(notification.buttons || []),
      userUid,
      title,
      body,
      redeemRequestId: String(notification.redeemRequestId || ''),
      transactionId: String(notification.transactionId || ''),
      shopId: String(notification.shopId || ''),
      campaignId: String(notification.campaignId || ''),
      packageId: String(notification.packageId || ''),
      rechargeId: String(notification.rechargeId || ''),
    };

    // Android and Web render data messages themselves so action buttons are
    // present in the background, without a second automatic FCM notification.
    // iOS uses a visible APNs alert + a notification service extension.
    const responses = [];
    let successCount = 0;
    let failureCount = 0;
    for (let offset = 0; offset < tokens.length; offset += 500) {
      const response = await admin.messaging().sendEachForMulticast({
        tokens: tokens.slice(offset, offset + 500),
        data,
        android: {priority: 'high'},
        apns: {
          headers: {'apns-push-type': 'alert', 'apns-priority': '10'},
          payload: {aps: {alert: {title, body}, sound: 'default', badge: 1,
            'mutable-content': 1}},
        },
      });
      responses.push(...response.responses);
      successCount += response.successCount;
      failureCount += response.failureCount;
    }
    const response = {responses, successCount, failureCount};

    const invalidTokens = [];
    response.responses.forEach((result, index) => {
      if (result.success) return;
      const code = result.error?.code || '';
      console.error('FCM send failed.', {
        userUid,
        code,
        message: result.error?.message,
      });
      if ([
        'messaging/invalid-registration-token',
        'messaging/registration-token-not-registered',
      ].includes(code)) {
        invalidTokens.push(tokens[index]);
      }
    });

    if (invalidTokens.length > 0) {
      const cleanupBatch = db.batch();
      invalidTokens.forEach((token) => {
        (tokenDocuments.get(token) || []).forEach((reference) => {
          cleanupBatch.delete(reference);
        });
      });
      await cleanupBatch.commit();
    }

    await snapshot.ref.set({
      pushAttemptedAt: now(),
      pushSuccessCount: response.successCount,
      pushFailureCount: response.failureCount,
    }, {merge: true});

    return null;
  });
