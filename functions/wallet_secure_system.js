const functions = require('firebase-functions');
const admin = require('firebase-admin');
const crypto = require('crypto');
const https = require('https');

//admin.initializeApp();

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
const Timestamp = admin.firestore.Timestamp;

const COLLECTIONS = {
  users: 'users',
  shops: 'shops',
  recharges: 'recharges',
  walletLedger: 'walletLedger',
  referralEarnings: 'referralEarnings',
  redeemRequests: 'redeemRequests',
  fraudLogs: 'fraudLogs',
  walletSettings: 'walletSettings',
  cashfreeWebhookEvents: 'cashfreeWebhookEvents',
};

const DEFAULT_SETTINGS = {
  minWithdrawAmount: 100,
  autoPayoutLimit: 500,
  maxWithdrawalsPerMonth: 3,
  fraudFreezeScore: 100,
  reviewScore: 60,
  cashfreeMode: 'sandbox',
};

function money(value) {
  const n = Number(value || 0);
  return Math.round(n * 100) / 100;
}

function now() {
  return Timestamp.now();
}

async function getWalletSettings() {
  const doc = await db.collection(COLLECTIONS.walletSettings).doc('default').get();
  return {
    ...DEFAULT_SETTINGS,
    ...(doc.exists ? doc.data() : {}),
  };
}

function ledgerIdForReward(referrerUid, rechargeId, ruleCode) {
  return `${referrerUid}_${rechargeId}_${ruleCode}`;
}

function withdrawDebitLedgerId(userUid, requestId) {
  return `${userUid}_${requestId}_withdraw_debit`;
}

async function logFraud({
  userUid,
  reason,
  severity = 'high',
  amount = 0,
  source = 'system',
  metadata = {},
}) {
  await db.collection(COLLECTIONS.fraudLogs).add({
    userUid: userUid || null,
    reason,
    severity,
    amount: money(amount),
    source,
    metadata,
    createdAt: now(),
  });

  const score = severity === 'critical' ? 100 : severity === 'high' ? 60 : 25;

  if (userUid) {
    await db.collection(COLLECTIONS.users).doc(userUid).set({
      fraudScore: FieldValue.increment(score),
      walletStatus: score >= 100 ? 'frozen' : 'active',
      updatedAt: now(),
    }, {merge: true});
  }
}

async function resolveUserDoc(codeOrUid) {
  if (!codeOrUid) return null;

  const direct = await db.collection(COLLECTIONS.users).doc(codeOrUid).get();
  if (direct.exists) return direct;

  const byUserId = await db.collection(COLLECTIONS.users)
    .where('userId', '==', codeOrUid)
    .limit(1)
    .get();

  if (!byUserId.empty) return byUserId.docs[0];

  const byReferralCode = await db.collection(COLLECTIONS.users)
    .where('referralCode', '==', codeOrUid)
    .limit(1)
    .get();

  if (!byReferralCode.empty) return byReferralCode.docs[0];

  return null;
}

async function processSecureReferralRewards(rechargeId) {
  const rechargeRef = db.collection(COLLECTIONS.recharges).doc(rechargeId);
  const rechargeSnap = await rechargeRef.get();

  if (!rechargeSnap.exists) return;

  const recharge = rechargeSnap.data();

  if (recharge.status !== 'success' || recharge.paymentStatus !== 'captured') return;
  if (recharge.referralRewardProcessed === true) return;

  const shopId = recharge.shopId;
  if (!shopId) return;

  const shopRef = db.collection(COLLECTIONS.shops).doc(shopId);
  const shopSnap = await shopRef.get();

  if (!shopSnap.exists) return;

  const shop = shopSnap.data();

  const parentCodeOrUid = shop.referredByUserId || shop.referredBy || shop.referrerUid;

  if (!parentCodeOrUid || parentCodeOrUid === shop.ownerId) {
    await rechargeRef.set({
      referralRewardProcessed: true,
      referralRewardNote: 'No valid parent referrer',
      referralRewardProcessedAt: now(),
    }, {merge: true});
    return;
  }

  const parentDocResolved = await resolveUserDoc(parentCodeOrUid);

  if (!parentDocResolved || !parentDocResolved.exists) {
    await rechargeRef.set({
      referralRewardProcessed: true,
      referralRewardNote: 'Parent referrer not found',
      referralRewardProcessedAt: now(),
    }, {merge: true});
    return;
  }

  const parentUid = parentDocResolved.id;

  if (parentUid === shop.ownerId) {
    await logFraud({
      userUid: parentUid,
      reason: 'Self referral blocked',
      severity: 'critical',
      source: 'processSecureReferralRewards',
      metadata: {rechargeId, shopId},
    });

    await rechargeRef.set({
      referralRewardProcessed: true,
      referralRewardNote: 'Self referral blocked',
      referralRewardProcessedAt: now(),
    }, {merge: true});

    return;
  }

  const parent = parentDocResolved.data();
  const grandCodeOrUid = parent.referredByUserId || parent.referredBy || parent.referrerUid;

  let grandDocResolved = null;

  if (
    grandCodeOrUid &&
    grandCodeOrUid !== parentUid &&
    grandCodeOrUid !== shop.ownerId
  ) {
    grandDocResolved = await resolveUserDoc(grandCodeOrUid);
  }

  await db.runTransaction(async (transaction) => {
    const freshRechargeSnap = await transaction.get(rechargeRef);
    if (!freshRechargeSnap.exists) return;

    const freshRecharge = freshRechargeSnap.data();

    if (freshRecharge.status !== 'success' || freshRecharge.paymentStatus !== 'captured') return;
    if (freshRecharge.referralRewardProcessed === true) return;

    const freshShopSnap = await transaction.get(shopRef);
    if (!freshShopSnap.exists) return;

    const freshShop = freshShopSnap.data();
    if (!freshRecharge.ownerId || freshShop.ownerId !== freshRecharge.ownerId) {
      transaction.set(rechargeRef, {
        referralRewardProcessed: true,
        referralRewardNote: 'Recharge/shop owner mismatch',
        referralRewardProcessedAt: now(),
      }, {merge: true});
      return;
    }
    const newCount = Number(freshShop.referralRechargeCount || 0) + 1;

    const parentRef = db.collection(COLLECTIONS.users).doc(parentUid);
    const parentSnap = await transaction.get(parentRef);

    if (!parentSnap.exists) {
      transaction.set(rechargeRef, {
        referralRewardProcessed: true,
        referralRewardNote: 'Parent referrer missing during transaction',
        referralRewardProcessedAt: now(),
      }, {merge: true});
      return;
    }

    let grandRef = null;
    let grandSnap = null;

    if (grandDocResolved && grandDocResolved.exists) {
      grandRef = db.collection(COLLECTIONS.users).doc(grandDocResolved.id);
      grandSnap = await transaction.get(grandRef);
    }

    const directAmount = newCount === 1 ? 50 : 40;
    const directRule = newCount === 1
      ? 'referral_first_recharge'
      : 'referral_second_recharge';

    const directLedgerRef = db.collection(COLLECTIONS.walletLedger)
      .doc(ledgerIdForReward(parentUid, rechargeId, directRule));

    const directLedgerSnap = await transaction.get(directLedgerRef);

    let indirectLedgerRef = null;
    let indirectLedgerSnap = null;

    if (newCount === 1 && grandSnap && grandSnap.exists) {
      indirectLedgerRef = db.collection(COLLECTIONS.walletLedger)
        .doc(ledgerIdForReward(grandRef.id, rechargeId, 'indirect_referral_first_recharge'));

      indirectLedgerSnap = await transaction.get(indirectLedgerRef);
    }

    transaction.update(shopRef, {
      referralRechargeCount: newCount,
      updatedAt: now(),
    });

    if (newCount > 2) {
      transaction.set(rechargeRef, {
        referralRewardProcessed: true,
        referralRewardNote: 'No reward after second recharge',
        referralRewardProcessedAt: now(),
      }, {merge: true});
      return;
    }

    if (!directLedgerSnap.exists) {
      transaction.set(directLedgerRef, {
        userUid: parentUid,
        direction: 'credit',
        amount: directAmount,
        ruleCode: directRule,
        type: 'referral_reward',
        rechargeId,
        fromShopId: shopId,
        fromUserId: freshShop.ownerId || '',
        level: 1,
        rechargeNumber: newCount,
        status: 'posted',
        description: newCount === 1
          ? 'Direct referral first recharge reward'
          : 'Direct referral second recharge reward',
        createdAt: now(),
      });

      transaction.update(parentRef, {
        walletBalance: FieldValue.increment(directAmount),
        availableWalletBalance: FieldValue.increment(directAmount),
        totalEarnings: FieldValue.increment(directAmount),
        directReferralsCount: newCount === 1 ? FieldValue.increment(1) : FieldValue.increment(0),
        updatedAt: now(),
      });

      transaction.set(
        db.collection(COLLECTIONS.referralEarnings).doc(`${parentUid}_${rechargeId}_${directRule}`),
        {
          amount: directAmount,
          fromShopId: shopId,
          fromShopName: freshShop.shopName || '',
          fromUserId: freshShop.ownerId || '',
          referrerUid: parentUid,
          referrerName: parentSnap.data().fullName || parentSnap.data().username || '',
          level: 1,
          type: 'Direct Referral',
          rechargeNumber: newCount,
          status: 'credited',
          ledgerId: directLedgerRef.id,
          createdAt: now(),
        },
        {merge: true},
      );
    }

    if (
      newCount === 1 &&
      grandRef &&
      grandSnap &&
      grandSnap.exists &&
      indirectLedgerRef &&
      indirectLedgerSnap &&
      !indirectLedgerSnap.exists
    ) {
      transaction.set(indirectLedgerRef, {
        userUid: grandRef.id,
        direction: 'credit',
        amount: 10,
        ruleCode: 'indirect_referral_first_recharge',
        type: 'referral_reward',
        rechargeId,
        fromShopId: shopId,
        fromUserId: freshShop.ownerId || '',
        level: 2,
        rechargeNumber: 1,
        status: 'posted',
        description: 'Indirect referral first recharge reward',
        createdAt: now(),
      });

      transaction.update(grandRef, {
        walletBalance: FieldValue.increment(10),
        availableWalletBalance: FieldValue.increment(10),
        totalEarnings: FieldValue.increment(10),
        indirectReferralsCount: FieldValue.increment(1),
        updatedAt: now(),
      });

      transaction.set(
        db.collection(COLLECTIONS.referralEarnings).doc(`${grandRef.id}_${rechargeId}_indirect_referral_first_recharge`),
        {
          amount: 10,
          fromShopId: shopId,
          fromShopName: freshShop.shopName || '',
          fromUserId: freshShop.ownerId || '',
          referrerUid: grandRef.id,
          referrerName: grandSnap.data().fullName || grandSnap.data().username || '',
          level: 2,
          type: 'Indirect Referral',
          rechargeNumber: 1,
          status: 'credited',
          ledgerId: indirectLedgerRef.id,
          createdAt: now(),
        },
        {merge: true},
      );
    }

    transaction.set(rechargeRef, {
      referralRewardProcessed: true,
      referralRewardProcessedAt: now(),
    }, {merge: true});
  });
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
        suspicious.push({
          ledgerId: doc.id,
          reason: 'Invalid credit amount/rule',
          amount,
        });
      }
    }

    if (d.direction === 'debit') {
      debits += amount;
    }
  });

  return {
    credits: money(credits),
    debits: money(debits),
    balance: money(credits - debits),
    suspicious,
  };
}

exports.auditWallet = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const userUid = data.userUid || context.auth.uid;

  if (userUid !== context.auth.uid && context.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admin required');
  }

  const audit = await calculateWalletAudit(userUid);

  if (audit.suspicious.length) {
    await logFraud({
      userUid,
      reason: 'Wallet audit found invalid credits',
      severity: 'critical',
      metadata: audit,
    });
  }

  return audit;
});


/// Added clean upi and bank detail entry
/*exports.createWithdrawRequest = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const userUid = context.auth.uid;
  const amount = money(data.amount);
  const savedMethodId = (data.savedMethodId || '').toString().trim();
  const settings = await getWalletSettings();

  if (!savedMethodId) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'Please verify and select payout method first',
    );
  }

  if (amount < settings.minWithdrawAmount) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      `Minimum withdrawal is ₹${settings.minWithdrawAmount}`,
    );
  }

  const methodRef = db
    .collection(COLLECTIONS.users)
    .doc(userUid)
    .collection('payoutMethods')
    .doc(savedMethodId);

  const methodDoc = await methodRef.get();

  if (!methodDoc.exists) {
    throw new functions.https.HttpsError(
      'not-found',
      'Selected payout method not found',
    );
  }

  const method = methodDoc.data();

  if (method.verified !== true || method.provider !== 'cashfree') {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'Selected payout method is not verified',
    );
  }

  const paymentMethod = (method.type || '').toString().toLowerCase();

  if (!['upi', 'bank'].includes(paymentMethod)) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Invalid saved payout method',
    );
  }

  if (paymentMethod === 'upi' && !method.upiId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Verified UPI ID missing',
    );
  }

  if (paymentMethod === 'bank') {
    if (!method.accountNumber || !method.ifsc || !method.accountHolderName) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Verified bank details missing',
      );
    }
  }

  const monthStart = new Date();
  monthStart.setDate(1);
  monthStart.setHours(0, 0, 0, 0);

  const existing = await db
    .collection(COLLECTIONS.redeemRequests)
    .where('userUid', '==', userUid)
    .where('requestedAt', '>=', Timestamp.fromDate(monthStart))
    .where('status', 'in', ['pending', 'approved', 'processing', 'completed'])
    .get();

  if (existing.size >= settings.maxWithdrawalsPerMonth) {
    throw new functions.https.HttpsError(
      'resource-exhausted',
      `Only ${settings.maxWithdrawalsPerMonth} withdrawals allowed per month`,
    );
  }

  const audit = await calculateWalletAudit(userUid);

  let requestId = null;
  let autoEligible = false;

  await db.runTransaction(async (transaction) => {
    const userRef = db.collection(COLLECTIONS.users).doc(userUid);
    const userDoc = await transaction.get(userRef);

    if (!userDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'User not found');
    }

    const user = userDoc.data();

    if ((user.walletStatus || 'active') === 'frozen') {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Wallet is frozen',
      );
    }

    if (Number(user.fraudScore || 0) >= settings.fraudFreezeScore) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Wallet blocked for review',
      );
    }

    const available = money(user.availableWalletBalance ?? user.walletBalance ?? 0);

    if (available < amount) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Insufficient available wallet balance',
      );
    }

    const stored = money(user.walletBalance || 0);

    if (audit.suspicious.length || Math.abs(audit.balance - stored) > 0.01) {
      transaction.set(db.collection(COLLECTIONS.fraudLogs).doc(), {
        userUid,
        reason: 'Wallet balance mismatch before withdrawal',
        severity: 'critical',
        amount,
        source: 'createWithdrawRequest',
        metadata: { audit, stored },
        createdAt: now(),
      });

      transaction.update(userRef, {
        fraudScore: FieldValue.increment(100),
        walletStatus: 'frozen',
        updatedAt: now(),
      });

      throw new functions.https.HttpsError(
        'failed-precondition',
        'Wallet under review. Contact support.',
      );
    }

    const fraudScore = Number(user.fraudScore || 0);
    autoEligible =
      amount <= settings.autoPayoutLimit && fraudScore < settings.reviewScore;

    const redeemRef = db.collection(COLLECTIONS.redeemRequests).doc();
    requestId = redeemRef.id;

    transaction.set(redeemRef, {
      redeemId: `WD-${Date.now()}-${Math.floor(1000 + Math.random() * 9000)}`,
      userUid,
      amount,

      savedMethodId,
      paymentMethod,

      upiId: paymentMethod === 'upi' ? method.upiId : null,

      accountNumber: paymentMethod === 'bank' ? method.accountNumber : null,
      accountNumberMasked:
        paymentMethod === 'bank' ? method.accountNumberMasked || null : null,
      ifscCode: paymentMethod === 'bank' ? method.ifsc : null,
      accountHolderName:
        paymentMethod === 'bank' ? method.accountHolderName : method.accountHolderName || null,
      branchName: paymentMethod === 'bank' ? method.branchName || null : null,

      verification: {
        provider: 'cashfree',
        verified: true,
        verifiedAt: method.verifiedAt || null,
        accountHolderName: method.accountHolderName || null,
      },

      requestedAt: now(),
      updatedAt: now(),
      status: autoEligible ? 'approved' : 'pending',
      approvalMode: autoEligible ? 'automatic' : 'manual',
      lockedAmount: amount,
      fraudScoreAtRequest: fraudScore,
      remarks: autoEligible
        ? 'Auto approved by wallet rules'
        : 'Waiting for admin approval',
    });

    transaction.update(userRef, {
      availableWalletBalance: FieldValue.increment(-amount),
      lockedWalletBalance: FieldValue.increment(amount),
      updatedAt: now(),
    });

    transaction.update(methodRef, {
      lastUsedAt: now(),
      useCount: FieldValue.increment(1),
    });
  });

  if (autoEligible) {
    const payout = await startPayoutForRequest(
      requestId,
      'system',
      'Automatic payout started. Waiting for Cashfree webhook.',
    );

    return {
      success: true,
      requestId,
      autoPayoutStarted: true,
      transferId: payout.transferId,
    };
  }

  return {
    success: true,
    requestId,
    autoPayoutStarted: false,
  };
});*/



function getRawBody(req) {
  if (req.rawBody) return req.rawBody;

  if (Buffer.isBuffer(req.body)) return req.body;

  if (typeof req.body === 'string') return Buffer.from(req.body);

  return Buffer.from(JSON.stringify(req.body || {}));
}





exports.updateWalletSettings = functions.https.onCall(async (data, context) => {
  if (!context.auth || context.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admin required');
  }

  const allowed = [
    'minWithdrawAmount',
    'autoPayoutLimit',
    'maxWithdrawalsPerMonth',
    'fraudFreezeScore',
    'reviewScore',
    'cashfreeMode',
  ];

  const update = {
    updatedAt: now(),
    updatedBy: context.auth.uid,
  };

  allowed.forEach((k) => {
    if (data[k] !== undefined) update[k] = data[k];
  });

  await db.collection(COLLECTIONS.walletSettings)
    .doc('default')
    .set(update, {merge: true});

  return {success: true};
});

exports.scanInvalidWalletCredits = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async () => {
    const invalid = await db.collection(COLLECTIONS.walletLedger)
      .where('direction', '==', 'credit')
      .get();

    const batch = db.batch();
    let count = 0;

    invalid.forEach((doc) => {
      const d = doc.data();
      const amount = money(d.amount);

      const ok =
        (d.ruleCode === 'referral_first_recharge' && amount === 50) ||
        (d.ruleCode === 'referral_second_recharge' && amount === 40) ||
        (d.ruleCode === 'indirect_referral_first_recharge' && amount === 10);

      if (!ok) {
        count++;

        batch.set(db.collection(COLLECTIONS.fraudLogs).doc(), {
          userUid: d.userUid,
          reason: 'Invalid wallet credit detected by scheduled scan',
          severity: 'critical',
          amount,
          ledgerId: doc.id,
          createdAt: now(),
        });

        batch.update(db.collection(COLLECTIONS.users).doc(d.userUid), {
          walletStatus: 'frozen',
          fraudScore: FieldValue.increment(100),
          updatedAt: now(),
        });
      }
    });

    if (count) await batch.commit();

    return null;
  });

module.exports.processSecureReferralRewards = processSecureReferralRewards;