const {name: APP_NAME} = require("./app_branding.json");
/**
 * Union Bank bulk withdrawal patch.
 *
 * Add this file's exports to your Firebase functions/index.js.
 * Replace your old Cashfree withdrawal start flow with this bank-file flow.
 * Required admin custom claim: { admin: true }
 *
 * Firestore collections used:
 * - users/{uid}
 * - users/{uid}/payoutMethods/{methodId}
 * - redeemRequests/{requestId}
 * - walletLedger/{ledgerId}
 * - fraudLogs/{id}
 * - payoutBatches/{batchId}
 * - walletSettings/default
 */

const functions = require('firebase-functions');
const admin = require('firebase-admin');

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
const Timestamp = admin.firestore.Timestamp;

const COLLECTIONS = {
  users: 'users',
  walletLedger: 'walletLedger',
  redeemRequests: 'redeemRequests',
  fraudLogs: 'fraudLogs',
  walletSettings: 'walletSettings',
  payoutBatches: 'payoutBatches',
};

const DEFAULT_SETTINGS = {
  minWithdrawAmount: 100,
  autoPayoutLimit: 500,
  maxWithdrawalsPerMonth: 3,
  fraudFreezeScore: 100,
  reviewScore: 60,
  bulkDebitAccountNumber: '',
  bulkDebitIfsc: '',
  bulkCorporateId: '',
  bulkEncryptionRequired: 'N',
};

function money(value) {
  const n = Number(value || 0);
  return Math.round(n * 100) / 100;
}

function now() {
  return Timestamp.now();
}

function requireAdmin(context) {
  if (!context.auth || context.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admin required');
  }
}

async function getWalletSettings() {
  const doc = await db.collection(COLLECTIONS.walletSettings).doc('default').get();
  return {...DEFAULT_SETTINGS, ...(doc.exists ? doc.data() : {})};
}

function withdrawDebitLedgerId(userUid, requestId) {
  return `${userUid}_${requestId}_withdraw_debit`;
}

function csvSafe(value, max = 140) {
  return String(value ?? '')
    .replace(/,/g, ' ')
    .replace(/[\r\n]/g, ' ')
    .trim()
    .slice(0, max);
}

function maskAccount(accountNumber) {
  const s = String(accountNumber || '');
  if (!s) return null;
  return `XXXXXX${s.slice(-4)}`;
}

async function calculateWalletAudit(userUid) {
  const ledgers = await db.collection(COLLECTIONS.walletLedger)
    .where('userUid', '==', userUid)
    .get();

  let credits = 0;
  let debits = 0;
  const suspicious = [];

  ledgers.forEach((doc) => {
    const d = doc.data();
    const amount = money(d.amount);
    if (d.direction === 'credit') {
      credits += amount;
      const valid =
        (d.ruleCode === 'referral_first_recharge' && amount === 50) ||
        (d.ruleCode === 'referral_second_recharge' && amount === 40) ||
        (d.ruleCode === 'indirect_referral_first_recharge' && amount === 10);
      if (!valid) {
        suspicious.push({ledgerId: doc.id, reason: 'Invalid referral credit rule/amount', amount});
      }
    }
    if (d.direction === 'debit') debits += amount;
  });

  return {credits: money(credits), debits: money(debits), balance: money(credits - debits), suspicious};
}

async function countMonthlyWithdrawals(userUid) {
  const monthStart = new Date();
  monthStart.setDate(1);
  monthStart.setHours(0, 0, 0, 0);

  const snap = await db.collection(COLLECTIONS.redeemRequests)
    .where('userUid', '==', userUid)
    .where('requestedAt', '>=', Timestamp.fromDate(monthStart))
    .where('status', 'in', ['pending', 'approved', 'bank_file_generated', 'bank_processing', 'completed'])
    .get();

  return snap.size;
}

function check(code, title, passed, message, severity = 'medium', metadata = {}) {
  return {code, title, passed, message, severity, metadata};
}

/*async function buildSecurityChecks({userUid, amount, paymentMethod, method, settings}) {
  const checks = [];
  const [userDoc, audit, monthlyCount] = await Promise.all([
    db.collection(COLLECTIONS.users).doc(userUid).get(),
    calculateWalletAudit(userUid),
    countMonthlyWithdrawals(userUid),
  ]);

  if (!userDoc.exists) {
    checks.push(check('USER_EXISTS', 'User account exists', false, 'User document not found', 'critical'));
    return {user: null, audit, monthlyCount, checks, blocked: true};
  }

  const user = userDoc.data();
  const storedWallet = money(user.walletBalance || 0);
  const available = money(user.availableWalletBalance ?? user.walletBalance ?? 0);
  const fraudScore = Number(user.fraudScore || 0);
  const walletStatus = String(user.walletStatus || 'active');

  checks.push(check('MIN_AMOUNT', 'Minimum amount', amount >= settings.minWithdrawAmount, `Minimum withdrawal is ₹${settings.minWithdrawAmount}`));
  checks.push(check('MONTHLY_LIMIT', 'Monthly withdrawal limit', monthlyCount < settings.maxWithdrawalsPerMonth, `Used ${monthlyCount}/${settings.maxWithdrawalsPerMonth} monthly withdrawals`));
  checks.push(check('WALLET_NOT_FROZEN', 'Wallet not frozen', walletStatus !== 'frozen', `Wallet status: ${walletStatus}`, 'critical'));
  checks.push(check('FRAUD_SCORE', 'Fraud score under limit', fraudScore < settings.fraudFreezeScore, `Fraud score ${fraudScore}, freeze score ${settings.fraudFreezeScore}`, 'critical'));
  checks.push(check('AVAILABLE_BALANCE', 'Available balance enough', available >= amount, `Available ₹${available}, requested ₹${amount}`, 'high'));
  checks.push(check('WALLET_AUDIT', 'Wallet ledger audit', audit.suspicious.length === 0 && Math.abs(audit.balance - storedWallet) <= 0.01, `Ledger balance ₹${audit.balance}, stored wallet ₹${storedWallet}`, 'critical', {audit}));

  const isBank = paymentMethod === 'bank';
  checks.push(check('METHOD_TYPE', 'Payout method type', ['bank'].includes(paymentMethod), 'Union bulk file supports bank account payout only. UPI must be handled separately or converted to bank method.', 'high'));
  checks.push(check('BANK_ACCOUNT_PRESENT', 'Bank account present', isBank && !!method.accountNumber, 'Bank account number is required'));
  checks.push(check('IFSC_PRESENT', 'IFSC present', isBank && /^[A-Z]{4}0[A-Z0-9]{6}$/.test(String(method.ifsc || '').toUpperCase()), 'Valid IFSC is required'));
  checks.push(check('HOLDER_NAME_PRESENT', 'Holder name present', isBank && !!method.accountHolderName, 'Account holder name is required'));
  checks.push(check('METHOD_VERIFICATION', 'Payout method verified', method.verified === true || method.savedAfterSuccessfulPayout === true, 'Method must be verified before bank export', 'high'));

  const criticalFailed = checks.some((c) => c.passed !== true && ['critical', 'high'].includes(c.severity));
  const reviewRequired = fraudScore >= settings.reviewScore || checks.some((c) => c.passed !== true);

  return {user, audit, monthlyCount, checks, blocked: criticalFailed, reviewRequired, fraudScore, available, storedWallet};
}*/

async function buildSecurityChecks({userUid, amount, paymentMethod, method, settings}) {
  const checks = [];
  const [userDoc, audit, monthlyCount] = await Promise.all([
    db.collection(COLLECTIONS.users).doc(userUid).get(),
    calculateWalletAudit(userUid),
    countMonthlyWithdrawals(userUid),
  ]);

  if (!userDoc.exists) {
    checks.push(check('USER_EXISTS', 'User account exists', false, 'User document not found', 'critical'));
    return {user: null, audit, monthlyCount, checks, blocked: true};
  }

  const user = userDoc.data();
  const storedWallet = money(user.walletBalance || 0);
  const available = money(user.availableWalletBalance ?? user.walletBalance ?? 0);
  const fraudScore = Number(user.fraudScore || 0);
  const walletStatus = String(user.walletStatus || 'active');

  checks.push(check('MIN_AMOUNT', 'Minimum amount', amount >= settings.minWithdrawAmount, `Minimum withdrawal is ₹${settings.minWithdrawAmount}`));
  checks.push(check('MONTHLY_LIMIT', 'Monthly withdrawal limit', monthlyCount < settings.maxWithdrawalsPerMonth, `Used ${monthlyCount}/${settings.maxWithdrawalsPerMonth} monthly withdrawals`));
  checks.push(check('WALLET_NOT_FROZEN', 'Wallet not frozen', walletStatus !== 'frozen', `Wallet status: ${walletStatus}`, 'critical'));
  checks.push(check('FRAUD_SCORE', 'Fraud score under limit', fraudScore < settings.fraudFreezeScore, `Fraud score ${fraudScore}, freeze score ${settings.fraudFreezeScore}`, 'critical'));
  checks.push(check('AVAILABLE_BALANCE', 'Available balance enough', available >= amount, `Available ₹${available}, requested ₹${amount}`, 'high'));
  checks.push(check('WALLET_AUDIT', 'Wallet ledger audit', audit.suspicious.length === 0 && Math.abs(audit.balance - storedWallet) <= 0.01, `Ledger balance ₹${audit.balance}, stored wallet ₹${storedWallet}`, 'critical', {audit}));

 /* const isBank = paymentMethod === 'bank';

  checks.push(check(
    'METHOD_TYPE',
    'Payout method type',
    ['bank'].includes(paymentMethod),
    'Union bulk file currently supports bank account payout only.',
    'high',
  ));*/

  const isBank = paymentMethod === 'bank';
  const isUpi = paymentMethod === 'upi';

  checks.push(check(
    'METHOD_TYPE',
    'Payout method type',
    ['bank', 'upi'].includes(paymentMethod),
    'Bulk payout supports bank and UPI payout.',
    'high',
  ));

  checks.push(check(
    'BANK_OR_UPI_PRESENT',
    'Bank or UPI present',
    (isBank && !!method.accountNumber && !!method.ifsc && !!method.accountHolderName) ||
    (isUpi && !!method.upiId),
    'Bank details or UPI ID is required',
  ));

 // checks.push(check('BANK_ACCOUNT_PRESENT', 'Bank account present', isBank && !!method.accountNumber, 'Bank account number is required'));
 // checks.push(check('IFSC_PRESENT', 'IFSC present', isBank && /^[A-Z]{4}0[A-Z0-9]{6}$/.test(String(method.ifsc || '').toUpperCase()), 'Valid IFSC is required'));
 // checks.push(check('HOLDER_NAME_PRESENT', 'Holder name present', isBank && !!method.accountHolderName, 'Account holder name is required'));

 if (isBank) {
   checks.push(check('BANK_ACCOUNT_PRESENT', 'Bank account present', !!method.accountNumber, 'Bank account number is required'));
   checks.push(check('IFSC_PRESENT', 'IFSC present', /^[A-Z]{4}0[A-Z0-9]{6}$/.test(String(method.ifsc || '').toUpperCase()), 'Valid IFSC is required'));
   checks.push(check('HOLDER_NAME_PRESENT', 'Holder name present', !!method.accountHolderName, 'Account holder name is required'));
 }

 if (isUpi) {
   checks.push(check(
     'UPI_PRESENT',
     'UPI ID present',
     /^[\w.\-]{2,256}@[a-zA-Z]{2,64}$/.test(String(method.upiId || '').trim()),
     'Valid UPI ID is required',
   ));
 }




  const methodTrusted =
    method.verified === true ||
    method.savedAfterSuccessfulPayout === true;

  const firstPayoutAllowed =
    method.provider === 'manual_union_bulk' ||
    method.savedAfterUserEntry === true;

  checks.push(check(
    'METHOD_VERIFICATION',
    'Payout method verification',
    methodTrusted || firstPayoutAllowed,
    'Method must be verified or manually approved for first payout',
    methodTrusted ? 'low' : 'medium',
    {methodTrusted, firstPayoutAllowed},
  ));

  const criticalFailed = checks.some(
    (c) => c.passed !== true && ['critical', 'high'].includes(c.severity),
  );

  const reviewRequired =
    fraudScore >= settings.reviewScore ||
    checks.some((c) => c.passed !== true) ||
    methodTrusted !== true;

  return {
    user,
    audit,
    monthlyCount,
    checks,
    blocked: criticalFailed,
    reviewRequired,
    fraudScore,
    available,
    storedWallet,
    methodTrusted,
    firstPayoutAllowed,
  };
}

exports.createWithdrawRequest = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const userUid = context.auth.uid;
  const amount = money(data.amount);
  const savedMethodId = String(data.savedMethodId || '').trim();
  const settings = await getWalletSettings();

  let methodRef = null;
  let method = null;
  let paymentMethod = '';

  if (savedMethodId) {
    methodRef = db.collection(COLLECTIONS.users).doc(userUid).collection('payoutMethods').doc(savedMethodId);
    const methodDoc = await methodRef.get();
    if (!methodDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Selected payout method not found');
    }
    method = methodDoc.data();
    paymentMethod = String(method.type || '').toLowerCase();
  } else {
    paymentMethod = String(data.paymentMethod || '').toLowerCase();
    method = {
      type: paymentMethod,
      verified: false,
      accountNumber: data.accountNumber || null,
      accountNumberMasked: maskAccount(data.accountNumber),
      ifsc: data.ifscCode || data.ifsc || null,
      accountHolderName: data.accountHolderName || null,
      branchName: data.branchName || null,
    };
  }

  if (!['upi', 'bank'].includes(paymentMethod)) {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid payout method');
  }

  const security = await buildSecurityChecks({userUid, amount, paymentMethod, method, settings});
  const failedChecks = security.checks.filter((c) => c.passed !== true);
 // const autoEligible = !security.blocked && !security.reviewRequired && amount <= settings.autoPayoutLimit;
  const autoEligible =!security.blocked && !security.reviewRequired && security.methodTrusted === true && amount <= settings.autoPayoutLimit;
  const status = security.blocked ? 'security_failed' : (autoEligible ? 'approved' : 'pending');
  const approvalMode = security.blocked ? 'blocked_by_security' : (autoEligible ? 'automatic_security_passed' : 'manual_review');

  let requestId = null;

  await db.runTransaction(async (transaction) => {
    const userRef = db.collection(COLLECTIONS.users).doc(userUid);
    const redeemRef = db.collection(COLLECTIONS.redeemRequests).doc();
    requestId = redeemRef.id;

    transaction.set(redeemRef, {
      redeemId: `WD-${Date.now()}-${Math.floor(1000 + Math.random() * 9000)}`,
      userUid,
      amount,
      savedMethodId: savedMethodId || null,
      paymentMethod,
      upiId: paymentMethod === 'upi' ? method.upiId || null : null,
      accountNumber: paymentMethod === 'bank' ? method.accountNumber || null : null,
      accountNumberMasked: paymentMethod === 'bank' ? method.accountNumberMasked || maskAccount(method.accountNumber) : null,
      ifscCode: paymentMethod === 'bank' ? String(method.ifsc || '').toUpperCase() : null,
      accountHolderName: method.accountHolderName || null,
      branchName: paymentMethod === 'bank' ? method.branchName || null : null,
      verification: {
        provider: method.provider || 'manual',
        verified: method.verified === true || method.savedAfterSuccessfulPayout === true,
        verifiedAt: method.verifiedAt || null,
        note: savedMethodId ? 'Saved payout method selected' : 'Manual details entered by user',
      },
      securityChecks: security.checks,
      failedSecurityChecks: failedChecks.map((c) => c.code),
      securitySummary: failedChecks.length ? failedChecks.map((c) => c.message).join(' | ') : 'All security checks passed',
      requestedAt: now(),
      updatedAt: now(),
      status,
      approvalMode,
      lockedAmount: security.blocked ? 0 : amount,
      fraudScoreAtRequest: security.fraudScore || 0,
      remarks: security.blocked
        ? `Blocked: ${failedChecks.map((c) => c.message).join(' | ')}`
        : (autoEligible ? 'Auto approved after security checks. Ready for bank file.' : 'Waiting for admin review after security checks.'),
    });

    if (!security.blocked) {
      transaction.update(userRef, {
        availableWalletBalance: FieldValue.increment(-amount),
        lockedWalletBalance: FieldValue.increment(amount),
        updatedAt: now(),
      });
    }

    if (security.blocked) {
      transaction.set(db.collection(COLLECTIONS.fraudLogs).doc(), {
        userUid,
        reason: 'Withdrawal blocked by security checks',
        severity: failedChecks.some((c) => c.severity === 'critical') ? 'critical' : 'high',
        amount,
        source: 'createWithdrawRequest',
        redeemRequestId: requestId,
        metadata: {failedChecks, allChecks: security.checks},
        createdAt: now(),
      });

      if (failedChecks.some((c) => c.severity === 'critical')) {
        transaction.set(userRef, {
          fraudScore: FieldValue.increment(100),
          walletStatus: 'frozen',
          updatedAt: now(),
        }, {merge: true});
      }
    }

    if (methodRef) {
      transaction.update(methodRef, {lastUsedAt: now(), useCount: FieldValue.increment(1)});
    }
  });

  return {
    success: !security.blocked,
    requestId,
    status,
    approvalMode,
    securityChecks: security.checks,
    message: security.blocked ? 'Withdrawal request recorded but blocked for admin review.' : 'Withdrawal request recorded.',
  };
});

exports.adminApproveBulkWithdraw = functions.https.onCall(async (data, context) => {
  requireAdmin(context);
  const requestId = data.requestId;
  if (!requestId) throw new functions.https.HttpsError('invalid-argument', 'requestId required');

  const reqRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);
  await db.runTransaction(async (transaction) => {
    const snap = await transaction.get(reqRef);
    if (!snap.exists) throw new functions.https.HttpsError('not-found', 'Request not found');
    const req = snap.data();
    if (req.status !== 'pending') {
      throw new functions.https.HttpsError('failed-precondition', `Cannot approve ${req.status}`);
    }
    const failed = Array.isArray(req.failedSecurityChecks) ? req.failedSecurityChecks : [];
    if (failed.length) {
      throw new functions.https.HttpsError('failed-precondition', `Security checks failed: ${failed.join(', ')}`);
    }
    transaction.update(reqRef, {
      status: 'approved',
      approvalMode: 'manual_security_passed',
      approvedBy: context.auth.uid,
      approvedAt: now(),
      remarks: data.remarks || 'Approved by admin for Union Bank bulk payout file',
      updatedAt: now(),
    });
  });
  return {success: true};
});

exports.adminRejectBulkWithdraw = functions.https.onCall(async (data, context) => {
  requireAdmin(context);
  const requestId = data.requestId;
  const remarks = data.remarks || 'Rejected by admin';
  if (!requestId) throw new functions.https.HttpsError('invalid-argument', 'requestId required');

  await db.runTransaction(async (transaction) => {
    const reqRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);
    const reqDoc = await transaction.get(reqRef);
    if (!reqDoc.exists) throw new functions.https.HttpsError('not-found', 'Request not found');
    const req = reqDoc.data();
    if (['completed', 'rejected'].includes(req.status)) return;

    const locked = money(req.lockedAmount || req.amount || 0);
    if (locked > 0) {
      transaction.update(db.collection(COLLECTIONS.users).doc(req.userUid), {
        availableWalletBalance: FieldValue.increment(locked),
        lockedWalletBalance: FieldValue.increment(-locked),
        updatedAt: now(),
      });
    }
    transaction.update(reqRef, {
      status: 'rejected',
      lockedAmount: 0,
      remarks,
      processedBy: context.auth.uid,
      processedAt: now(),
      updatedAt: now(),
    });
  });
  return {success: true};
});

exports.adminGenerateUnionBulkFile = functions.https.onCall(async (data, context) => {
  requireAdmin(context);
  const settings = await getWalletSettings();
  const corporateId = csvSafe(data.corporateId || settings.bulkCorporateId, 32);
  const debitAccountNumber = csvSafe(data.debitAccountNumber || settings.bulkDebitAccountNumber, 24);
  const debitIfsc = csvSafe(data.debitIfsc || settings.bulkDebitIfsc, 12);
  const sequenceNumber = csvSafe(data.sequenceNumber || String(Date.now()).slice(-6), 6).replace(/\D/g, '').padStart(6, '0').slice(-6);
  const limit = Math.min(Number(data.limit || 250), 500);

  if (!corporateId || !debitAccountNumber || !debitIfsc) {
    throw new functions.https.HttpsError('failed-precondition', 'Set bulkCorporateId, bulkDebitAccountNumber and bulkDebitIfsc in walletSettings/default or pass them from admin panel.');
  }

  const snap = await db.collection(COLLECTIONS.redeemRequests)
    .where('status', '==', 'approved')
   // .where('paymentMethod', '==', 'bank')
   .where('paymentMethod', 'in', ['bank', 'upi'])
    .orderBy('requestedAt', 'asc')
    .limit(limit)
    .get();

  if (snap.empty) return {success: false, message: 'No approved bank withdrawal requests'};

  const rows = [];
  rows.push(['FILEHDR', corporateId, sequenceNumber, settings.bulkEncryptionRequired || 'N', `${APP_NAME} wallet withdrawals`].join(','));

  let totalAmount = 0;
  const requestIds = [];
  const invalid = [];

  snap.docs.forEach((doc) => {
    const d = doc.data();
    const failed = Array.isArray(d.failedSecurityChecks) ? d.failedSecurityChecks : [];
    if (failed.length || !d.accountNumber || !d.ifscCode || !d.accountHolderName) {
      invalid.push({requestId: doc.id, failed});
      return;
    }
    const amount = money(d.amount);
    totalAmount += amount;
    requestIds.push(doc.id);

    rows.push([
      amount >= 200000 ? 'RTGS' : 'NEFT',
      debitIfsc,
      debitAccountNumber,
      csvSafe(d.ifscCode, 12),
      csvSafe(d.accountNumber, 24),
      'INR',
      amount.toFixed(2),
      csvSafe(d.redeemId || doc.id, 140),
      csvSafe(d.accountHolderName, 40),
      csvSafe(d.userEmail || '', 80),
      csvSafe(d.userMobile || '', 20),
    ].join(','));
  });

  if (!requestIds.length) return {success: false, message: 'Approved requests exist but none are valid for bank export', invalid};

  const batchRef = db.collection(COLLECTIONS.payoutBatches).doc(`UBI-${Date.now()}-${sequenceNumber}`);
  const fileName = `${batchRef.id}.csv`;
  const csv = rows.join('\n');

  const batch = db.batch();
  batch.set(batchRef, {
    bank: 'union_bank_of_india',
    format: 'bulk_neft_rtgs_csv',
    status: 'file_generated',
    fileName,
    corporateId,
    sequenceNumber,
    count: requestIds.length,
    totalAmount: money(totalAmount),
    requestIds,
    invalidSkipped: invalid,
    generatedAt: now(),
    generatedBy: context.auth.uid ,
  });

  requestIds.forEach((id) => {
    batch.update(db.collection(COLLECTIONS.redeemRequests).doc(id), {
      status: 'bank_file_generated',
      payoutBatchId: batchRef.id,
      bankFileName: fileName,
      bankFileGeneratedAt: now(),
      updatedAt: now(),
    });
  });

  await batch.commit();
  return {success: true, batchId: batchRef.id, fileName, csv, count: requestIds.length, totalAmount: money(totalAmount), invalidSkipped: invalid.length};
});

exports.savePayoutMethod = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const userUid = context.auth.uid;
  const paymentMethod = String(data.paymentMethod || '').toLowerCase();

  if (!['upi', 'bank'].includes(paymentMethod)) {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid method');
  }

  const methodRef = db
    .collection(COLLECTIONS.users)
    .doc(userUid)
    .collection('payoutMethods')
    .doc();

  const payload = {
    type: paymentMethod,
    provider: 'manual_union_bulk',
    verified: false,
    active: true,
    savedAfterUserEntry: true,
    createdAt: now(),
    updatedAt: now(),
  };

  if (paymentMethod === 'upi') {
    payload.upiId = data.upiId || null;
    payload.accountHolderName = data.accountHolderName || '';
  }

  if (paymentMethod === 'bank') {
    payload.accountNumber = data.accountNumber || null;
    payload.accountNumberMasked = maskAccount(data.accountNumber);
    payload.ifsc = String(data.ifscCode || data.ifsc || '').toUpperCase();
    payload.accountHolderName = data.accountHolderName || '';
    payload.branchName = data.branchName || '';
  }

  await methodRef.set(payload);

  return {
    success: true,
    methodId: methodRef.id,
  };
});

function parseBankReply(csvText) {
  const lines = String(csvText || '').split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
  const records = [];
  for (const line of lines) {
    const cols = line.split(',').map((x) => x.trim());
    const joined = line.toLowerCase();
    if (joined.includes('reference') && joined.includes('status')) continue;
    const reference = cols[0] || cols[7] || '';
    const status = (cols[1] || cols[11] || '').toUpperCase();
    const utr = cols[2] || cols[12] || '';
    const reason = cols[3] || cols[13] || '';
    if (reference) records.push({reference, status, utr, reason, raw: cols});
  }
  return records;
}

/*async function markPayoutCompleted(transaction, reqRef, reqDoc, utr, raw) {
  const req = reqDoc.data();
  const debitRef = db.collection(COLLECTIONS.walletLedger).doc(withdrawDebitLedgerId(req.userUid, reqRef.id));
  const debitDoc = await transaction.get(debitRef);
  if (!debitDoc.exists) {
    transaction.set(debitRef, {
      userUid: req.userUid,
      direction: 'debit',
      type: 'withdrawal',
      ruleCode: 'union_bank_bulk_withdrawal',
      amount: money(req.amount),
      redeemRequestId: reqRef.id,
      payoutBatchId: req.payoutBatchId || null,
      transactionId: utr || null,
      status: 'posted',
      createdAt: now(),
    });
    transaction.update(db.collection(COLLECTIONS.users).doc(req.userUid), {
      walletBalance: FieldValue.increment(-money(req.amount)),
      lockedWalletBalance: FieldValue.increment(-money(req.lockedAmount || req.amount)),
      totalWithdrawn: FieldValue.increment(money(req.amount)),
      updatedAt: now(),
    });
  }
  transaction.update(reqRef, {
    status: 'completed',
    transactionId: utr || null,
    bankResponseRaw: raw,
    processedAt: now(),
    updatedAt: now(),
    lockedAmount: 0,
    remarks: 'Completed from Union Bank response file',
  });
}*/

async function markPayoutCompleted(transaction, reqRef, reqDoc, utr, raw) {
  const req = reqDoc.data();

  const debitRef = db
    .collection(COLLECTIONS.walletLedger)
    .doc(withdrawDebitLedgerId(req.userUid, reqRef.id));

  const debitDoc = await transaction.get(debitRef);

  if (!debitDoc.exists) {
    transaction.set(debitRef, {
      userUid: req.userUid,
      direction: 'debit',
      type: 'withdrawal',
      ruleCode: 'union_bank_bulk_withdrawal',
      amount: money(req.amount),
      redeemRequestId: reqRef.id,
      payoutBatchId: req.payoutBatchId || null,
      transactionId: utr || null,
      status: 'posted',
      createdAt: now(),
    });

    transaction.update(db.collection(COLLECTIONS.users).doc(req.userUid), {
      walletBalance: FieldValue.increment(-money(req.amount)),
      lockedWalletBalance: FieldValue.increment(-money(req.lockedAmount || req.amount)),
      totalWithdrawn: FieldValue.increment(money(req.amount)),
      updatedAt: now(),
    });
  }

  // Mark saved payout method as verified after successful transfer
  if (req.savedMethodId) {
    const methodRef = db
      .collection(COLLECTIONS.users)
      .doc(req.userUid)
      .collection('payoutMethods')
      .doc(req.savedMethodId);

    transaction.set(
      methodRef,
      {
        verified: true,
        savedAfterSuccessfulPayout: true,
        verifiedAt: now(),
        lastSuccessfulTransferAt: now(),
        updatedAt: now(),
      },
      {merge: true},
    );
  }

  transaction.update(reqRef, {
    status: 'completed',
    transactionId: utr || null,
    bankResponseRaw: raw,
    processedAt: now(),
    updatedAt: now(),
    lockedAmount: 0,
    remarks: 'Completed from Union Bank response file',
  });
}

async function markPayoutFailed(transaction, reqRef, reqDoc, reason, raw) {
  const req = reqDoc.data();
  const locked = money(req.lockedAmount || req.amount || 0);
  if (locked > 0) {
    transaction.update(db.collection(COLLECTIONS.users).doc(req.userUid), {
      availableWalletBalance: FieldValue.increment(locked),
      lockedWalletBalance: FieldValue.increment(-locked),
      updatedAt: now(),
    });
  }
  transaction.update(reqRef, {
    status: 'failed',
    lockedAmount: 0,
    bankResponseRaw: raw,
    failureReason: reason || 'Bank marked transaction failed',
    remarks: reason || 'Failed from Union Bank response file. Amount unlocked.',
    processedAt: now(),
    updatedAt: now(),
  });
}

exports.adminImportUnionBankReply = functions.https.onCall(async (data, context) => {
  requireAdmin(context);
  const batchId = data.batchId;
  const csvText = data.csvText;
  if (!batchId || !csvText) throw new functions.https.HttpsError('invalid-argument', 'batchId and csvText required');

  const records = parseBankReply(csvText);
  let completed = 0;
  let failed = 0;
  let processing = 0;
  const unmatched = [];

  for (const record of records) {
    const snap = await db.collection(COLLECTIONS.redeemRequests)
      .where('payoutBatchId', '==', batchId)
      .where('redeemId', '==', record.reference)
      .limit(1)
      .get();

    if (snap.empty) {
      unmatched.push(record.reference);
      continue;
    }

    const reqRef = snap.docs[0].ref;
    const status = record.status;

    await db.runTransaction(async (transaction) => {
      const reqDoc = await transaction.get(reqRef);
      if (!reqDoc.exists) return;
      const current = reqDoc.data().status;
      if (current === 'completed') return;

      if (['SUCCESS', 'COMPLETED', 'PAID', 'PROCESSED'].includes(status)) {
        await markPayoutCompleted(transaction, reqRef, reqDoc, record.utr, record.raw);
        completed++;
      } else if (['FAILED', 'REJECTED', 'RETURNED', 'REVERSED', 'CANCELLED', 'CANCELED'].includes(status)) {
        await markPayoutFailed(transaction, reqRef, reqDoc, record.reason, record.raw);
        failed++;
      } else {
        transaction.update(reqRef, {
          status: 'bank_processing',
          bankResponseRaw: record.raw,
          remarks: `Bank status: ${status || 'PROCESSING'}`,
          updatedAt: now(),
        });
        processing++;
      }
    });
  }

  await db.collection(COLLECTIONS.payoutBatches).doc(batchId).set({
    status: failed > 0 ? 'partially_reconciled' : 'reconciled',
    completed,
    failed,
    processing,
    unmatched,
    importedAt: now(),
    importedBy: context.auth.uid,
  }, {merge: true});

  return {success: true, completed, failed, processing, unmatched};
});
