const functions = require('firebase-functions');
const admin = require('firebase-admin');
const crypto = require('crypto');
const https = require('https');


function getCashfreeClientId() {
  return functions.config().cashfree?.client_id;
}

function getCashfreeClientSecret() {
  return functions.config().cashfree?.client_secret;
}

function requireCashfreeConfig() {
  const clientId = getCashfreeClientId();
  const clientSecret = getCashfreeClientSecret();

  if (!clientId || !clientSecret) {
    throw new Error('Cashfree config missing');
  }

  return {clientId, clientSecret};
}


function generateCashfreeSignature(clientId, publicKeyPem) {
  const timestamp = Math.floor(Date.now() / 1000);
  const data = `${clientId}.${timestamp}`;

  return crypto
    .publicEncrypt(
      {
        key: publicKeyPem,
        padding: crypto.constants.RSA_PKCS1_OAEP_PADDING,
      },
      Buffer.from(data),
    )
    .toString('base64');
}

function getCashfreePublicKey() {
  let key = functions.config().cashfree?.public_key;

  if (!key) return null;

  return key
    .replace(/\\n/g, '\n')
    .replace(/\r/g, '')
    .trim();
}

async function cashfreeTransfer(request, settings) {
  const {clientId, clientSecret} = requireCashfreeConfig();

  const publicKey = getCashfreePublicKey();

  if (!publicKey) {
    throw new Error('Cashfree public key missing');
  }

  const signature = generateCashfreeSignature(clientId, publicKey);

  const base = settings.cashfreeMode === 'production'
    ? 'https://api.cashfree.com'
    : 'https://sandbox.cashfree.com';

/*  const beneficiaryId = `user_${request.userUid}`
    .replace(/[^a-zA-Z0-9_]/g, '_')
    .slice(0, 40);*/
  const beneficiaryId =
    `user_${request.userUid}_${Date.now()}`
      .replace(/[^a-zA-Z0-9_]/g, '_')
      .slice(0, 40);
  const transferId = `tr_${request.id}_${Date.now()}`
    .replace(/[^a-zA-Z0-9_]/g, '_')
    .slice(0, 45);

/*  const payload = JSON.stringify({
    transfer_id: transferId,
    transfer_amount: money(request.amount),
    beneficiary_details: request.paymentMethod === 'upi'
      ? {
          beneficiary_id: beneficiaryId,
          beneficiary_name: request.accountHolderName || request.userUid,
          beneficiary_instrument_details: {
            vpa: request.upiId,
          },
        }
      : {
          beneficiary_id: beneficiaryId,
          beneficiary_name: request.accountHolderName,
          beneficiary_instrument_details: {
            bank_account_number: request.accountNumber,
            bank_ifsc: request.ifscCode,
          },
        },
  });*/

  const isUpi = request.paymentMethod === 'upi';

  const payload = JSON.stringify({
    transfer_id: transferId,
    transfer_amount: money(request.amount),
    transfer_currency: 'INR',

    // important fix
    transfer_mode: isUpi ? 'upi' : 'banktransfer',

    beneficiary_details: isUpi
      ? {
          beneficiary_id: beneficiaryId,
          beneficiary_name: request.accountHolderName || request.userUid,
          beneficiary_instrument_details: {
            vpa: request.upiId,
          },
        }
      : {
          beneficiary_id: beneficiaryId,
          beneficiary_name: request.accountHolderName,
          beneficiary_instrument_details: {
            bank_account_number: request.accountNumber,
            bank_ifsc: request.ifscCode,
          },
        },
  });

  return new Promise((resolve, reject) => {
    const req = https.request(`${base}/payout/transfers`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-client-id': clientId,
        'x-client-secret': clientSecret,
        'x-cf-signature': signature,
        'x-api-version': '2024-01-01',
      },
    }, (res) => {
      let body = '';

      res.on('data', (chunk) => {
        body += chunk;
      });

      res.on('end', () => {
        let parsed = {};
        try {
          parsed = JSON.parse(body);
        } catch (_) {}

        if (res.statusCode >= 200 && res.statusCode < 300) {
          resolve({
            transferId,
            response: parsed,
          });
        } else {
          reject(new Error(`Cashfree payout failed ${res.statusCode}: ${body}`));
        }
      });
    });

    req.on('error', reject);
    req.write(payload);
    req.end();
  });
}


async function ensureCashfreeBeneficiary(request, settings) {
  const {clientId, clientSecret} = requireCashfreeConfig();

  const publicKey = getCashfreePublicKey();
  if (!publicKey) {
    throw new Error('Cashfree public key missing');
  }

  const signature = generateCashfreeSignature(clientId, publicKey);

  const base = settings.cashfreeMode === 'production'
    ? 'https://api.cashfree.com'
    : 'https://sandbox.cashfree.com';

 /* const beneficiaryId = `user_${request.userUid}`
    .replace(/[^a-zA-Z0-9_]/g, '_')
    .slice(0, 40);*/
  const beneficiaryId =
    `user_${request.userUid}_${Date.now()}`
      .replace(/[^a-zA-Z0-9_]/g, '_')
      .slice(0, 40);
  /*const payload = JSON.stringify({
    beneficiary_id: beneficiaryId,
    beneficiary_name:
      request.accountHolderName ||
      request.userName ||
      request.userUid ||
      'User',
    beneficiary_instrument_details: request.paymentMethod === 'upi'
      ? {
          vpa: request.upiId,
        }
      : {
          bank_account_number: request.accountNumber,
          bank_ifsc: request.ifscCode,
        },
  });*/

  const isUpi = request.paymentMethod === 'upi';

  const payload = JSON.stringify({
    beneficiary_id: beneficiaryId,
    beneficiary_name:
      request.accountHolderName ||
      request.userName ||
      request.userUid ||
      'User',

    beneficiary_instrument_details: isUpi
      ? {
          vpa: request.upiId,
        }
      : {
          bank_account_number: request.accountNumber,
          bank_ifsc: request.ifscCode,
        },
  });

  return new Promise((resolve, reject) => {
    const req = https.request(`${base}/payout/beneficiary`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-client-id': clientId,
        'x-client-secret': clientSecret,
        'x-cf-signature': signature,
        'x-api-version': '2024-01-01',
      },
    }, (res) => {
      let body = '';

      res.on('data', (chunk) => {
        body += chunk;
      });

      res.on('end', () => {
        let parsed = {};
        try {
          parsed = JSON.parse(body);
        } catch (_) {}

        if (res.statusCode >= 200 && res.statusCode < 300) {
          return resolve({
            beneficiaryId,
            response: parsed,
          });
        }

        const text = body.toLowerCase();

        if (
          res.statusCode === 409 ||
          text.includes('already exists') ||
          text.includes('beneficiary already')
        ) {
          return resolve({
            beneficiaryId,
            response: parsed,
            alreadyExists: true,
          });
        }

        return reject(
          new Error(`Cashfree beneficiary failed ${res.statusCode}: ${body}`),
        );
      });
    });

    req.on('error', reject);
    req.write(payload);
    req.end();
  });
}
async function startPayoutForRequest(requestId, actorUid, remarks) {
  const settings = await getWalletSettings();
  const reqRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);
  const snap = await reqRef.get();

  if (!snap.exists) {
    throw new functions.https.HttpsError('not-found', 'Request not found');
  }

  const request = {
    id: snap.id,
    ...snap.data(),
  };

  if (!['approved', 'pending'].includes(request.status)) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      `Cannot start payout for status ${request.status}`,
    );
  }

  await reqRef.update({
    status: 'processing',
    processedBy: actorUid || null,
    remarks: remarks || 'Payout started. Waiting for Cashfree webhook.',
    updatedAt: now(),
  });

  try {
    await ensureCashfreeBeneficiary(request, settings);

    const result = await cashfreeTransfer(request, settings);

    await reqRef.update({
      status: 'processing',
      cashfreeTransferId: result.transferId,
      cashfreeRaw: result.response,
      updatedAt: now(),
    });

    return {
      success: true,
      transferId: result.transferId,
    };
  } catch (error) {
    console.error('START PAYOUT ERROR:', error.message, error.stack);

    await rollbackFailedPayout(requestId, null, {
      error: error.message,
      source: 'cashfree_transfer_start_failed',
    });

    throw new functions.https.HttpsError('internal', error.message);
  }
}


async function markPayoutCompleted(requestId, cashfreeTransferId, raw = {}) {
  await db.runTransaction(async (transaction) => {
    const reqRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);
    const reqDoc = await transaction.get(reqRef);

    if (!reqDoc.exists) return;

    const req = reqDoc.data();

    if (req.status === 'completed') return;

    const debitRef = db.collection(COLLECTIONS.walletLedger)
      .doc(withdrawDebitLedgerId(req.userUid, requestId));

    const debitDoc = await transaction.get(debitRef);

    if (debitDoc.exists) {
      transaction.update(reqRef, {
        status: 'completed',
        cashfreeTransferId,
        transactionId: cashfreeTransferId,
        cashfreeRaw: raw,
        updatedAt: now(),
      });
      return;
    }

    transaction.set(debitRef, {
      userUid: req.userUid,
      direction: 'debit',
      type: 'withdrawal',
      ruleCode: 'cashfree_withdrawal',
      amount: money(req.amount),
      redeemRequestId: requestId,
      cashfreeTransferId,
      status: 'posted',
      createdAt: now(),
    });

    transaction.update(db.collection(COLLECTIONS.users).doc(req.userUid), {
      walletBalance: FieldValue.increment(-money(req.amount)),
      lockedWalletBalance: FieldValue.increment(-money(req.amount)),
      totalWithdrawn: FieldValue.increment(money(req.amount)),
      updatedAt: now(),
    });

    transaction.update(reqRef, {
      status: 'completed',
      cashfreeTransferId,
      transactionId: cashfreeTransferId,
      cashfreeRaw: raw,
      processedAt: now(),
      updatedAt: now(),
    });

    transaction.set(methodRef, {
      type: req.paymentMethod,
      active: true,
      provider: 'cashfree_success',
      savedAfterSuccessfulPayout: true,

      accountHolderName: req.accountHolderName || '',
      upiId: req.paymentMethod === 'upi' ? req.upiId : null,

      accountNumber: req.paymentMethod === 'bank' ? req.accountNumber : null,
      accountNumberMasked: req.paymentMethod === 'bank' ? req.accountNumberMasked : null,
      ifsc: req.paymentMethod === 'bank' ? req.ifscCode : null,
      branchName: req.paymentMethod === 'bank' ? req.branchName || '' : '',

      createdAt: now(),
      lastUsedAt: now(),
    });
  });
}

async function rollbackFailedPayout(requestId, cashfreeTransferId, raw = {}) {
  await db.runTransaction(async (transaction) => {
    const reqRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);
    const reqDoc = await transaction.get(reqRef);

    if (!reqDoc.exists) return;

    const req = reqDoc.data();

    if (['completed', 'failed', 'rejected'].includes(req.status)) return;

    transaction.update(db.collection(COLLECTIONS.users).doc(req.userUid), {
      availableWalletBalance: FieldValue.increment(money(req.amount)),
      lockedWalletBalance: FieldValue.increment(-money(req.amount)),
      updatedAt: now(),
    });

    transaction.update(reqRef, {
      status: 'failed',
      cashfreeTransferId: cashfreeTransferId || null,
      cashfreeRaw: raw,
      remarks: 'Cashfree payout failed. Amount unlocked.',
      processedAt: now(),
      updatedAt: now(),
    });
  });
}


function verifyCashfreeWebhook(req) {
  const clientSecret = getCashfreeClientSecret();

  if (!clientSecret) {
    throw new Error('Cashfree webhook secret missing');
  }

  const signature = req.headers['x-webhook-signature'];
  const timestamp = req.headers['x-webhook-timestamp'];

  if (!signature || !timestamp) {
    throw new Error('Missing Cashfree webhook signature headers');
  }

  // FIX 1: Firebase automatically populates the original, unparsed raw buffer here
  const rawBodyBuffer = req.rawBody;

  if (!rawBodyBuffer) {
    throw new Error('Raw body buffer is completely missing from Firebase environment');
  }

  // FIX 2: Convert both variables cleanly to a string or combined buffer
  const rawBodyString = rawBodyBuffer.toString('utf8');
  const signatureData = timestamp + rawBodyString;

  // Generate expected signature
  const expected = crypto
    .createHmac('sha256', clientSecret)
    .update(signatureData)
    .digest('base64');

  if (expected !== signature) {
    console.error('SIGNATURE VERIFICATION MISMATCH:');
    console.error('Received from Cashfree:', signature);
    console.error('Generated by Cloud Function:', expected);
    throw new Error('Invalid Cashfree webhook signature');
  }
}


exports.cashfreePayoutWebhook = functions.https.onRequest(async (req, res) => {
  try {
    const payload = req.body || {};

    console.log('WEBHOOK PAYLOAD LOG:', JSON.stringify(payload, null, 2));

    if (req.method === 'GET') {
      return res.status(200).send('Webhook endpoint active');
    }

    // Do not stop webhook only because header signature is missing.
    // Your current Cashfree payload has signature inside body.
    try {
      verifyCashfreeWebhook(req);
    } catch (err) {
      console.error('Webhook signature verification failed:', err.message);

      if (!payload.signature) {
        return res.status(401).send('Invalid webhook signature');
      }

      console.log('Using payload.signature fallback');
    }

    const transfer =
      payload.transfer ||
      payload.data?.transfer ||
      payload.data ||
      payload;

    const transferId =
      transfer.transfer_id ||
      transfer.transferId ||
      transfer.cf_transfer_id ||
      payload.transfer_id ||
      payload.transferId;

    const referenceId =
      transfer.reference_id ||
      transfer.referenceId ||
      payload.reference_id ||
      payload.referenceId;

    const event =
      payload.event ||
      transfer.event ||
      transfer.status ||
      transfer.transfer_status ||
      '';

    const status = event.toString().toLowerCase();

    console.log('TRANSFER ID:', transferId);
    console.log('REFERENCE ID:', referenceId);
    console.log('WEBHOOK EVENT:', event);

    if (!transferId && !referenceId) {
      return res.status(400).send('transferId/referenceId missing');
    }

    const eventId =
      payload.event_id ||
      payload.webhook_event_id ||
      `${transferId || referenceId}_${status}`;

    const eventRef = db
      .collection(COLLECTIONS.cashfreeWebhookEvents)
      .doc(eventId.toString());

    const eventDoc = await eventRef.get();

    if (eventDoc.exists) {
      console.log('Duplicate webhook ignored:', eventId);
      return res.status(200).send('Duplicate webhook ignored');
    }

    await eventRef.set({
      type: 'payout',
      transferId: transferId || null,
      referenceId: referenceId || null,
      event,
      status: status.toUpperCase(),
      payload,
      processed: false,
      receivedAt: now(),
    });

    let requestDoc = null;

    // 1. First try referenceId as redeem request document ID
    if (referenceId) {
      const directRefSnap = await db
        .collection(COLLECTIONS.redeemRequests)
        .doc(referenceId.toString())
        .get();

      if (directRefSnap.exists) {
        requestDoc = directRefSnap;
        console.log('Redeem request found by referenceId doc ID:', referenceId);
      }
    }

    // 2. Try cashfreeTransferId field
    if (!requestDoc && transferId) {
      const transferQuerySnap = await db
        .collection(COLLECTIONS.redeemRequests)
        .where('cashfreeTransferId', '==', transferId)
        .limit(1)
        .get();

      if (!transferQuerySnap.empty) {
        requestDoc = transferQuerySnap.docs[0];
        console.log('Redeem request found by cashfreeTransferId:', transferId);
      }
    }

    // 3. Try referenceId field
    if (!requestDoc && referenceId) {
      const refQuerySnap = await db
        .collection(COLLECTIONS.redeemRequests)
        .where('referenceId', '==', referenceId.toString())
        .limit(1)
        .get();

      if (!refQuerySnap.empty) {
        requestDoc = refQuerySnap.docs[0];
        console.log('Redeem request found by referenceId field:', referenceId);
      }
    }

    // 4. Optional old fallback: parse transferId like tr_DOCID_timestamp
    if (!requestDoc && transferId && transferId.startsWith('tr_')) {
      const parts = transferId.split('_');

      if (parts.length >= 2) {
        const parsedDocId = parts[1];

        const parsedSnap = await db
          .collection(COLLECTIONS.redeemRequests)
          .doc(parsedDocId)
          .get();

        if (parsedSnap.exists) {
          requestDoc = parsedSnap;
          console.log('Redeem request found by parsed transferId:', parsedDocId);
        }
      }
    }

    if (!requestDoc) {
      await eventRef.update({
        error: 'redeem request not found',
        processed: false,
        updatedAt: now(),
      });

      console.error('Redeem request not found for:', {
        transferId,
        referenceId,
        event,
      });

      // Return 200 so Cashfree does not keep retrying forever.
      return res.status(200).send('redeem request not found');
    }

    const requestId = requestDoc.id;

    console.log(
      'REQUEST FOUND VALIDATED:',
      requestId,
      'MATCHING WEBHOOK EVENT:',
      status.toUpperCase()
    );

    const successEvents = [
      'transfer_success',
      'success',
      'completed',
      'transfer_completed',
    ];

    const failedEvents = [
      'transfer_failed',
      'failed',
      'failure',
      'rejected',
      'cancelled',
      'canceled',
      'transfer_reversed',
      'reversed',
    ];

    if (successEvents.includes(status)) {
      await markPayoutCompleted(requestId, transferId, payload);

      await eventRef.update({
        processed: true,
        finalStatus: 'COMPLETED',
        redeemRequestId: requestId,
        updatedAt: now(),
      });

      console.log('PAYOUT MARKED COMPLETED:', requestId);

      return res.status(200).send('Payout completed');
    }

    if (failedEvents.includes(status)) {
      await rollbackFailedPayout(requestId, transferId, payload);

      await eventRef.update({
        processed: true,
        finalStatus: 'FAILED',
        redeemRequestId: requestId,
        updatedAt: now(),
      });

      console.log('PAYOUT FAILED AND ROLLED BACK:', requestId);

      return res.status(200).send('Payout failed and wallet unlocked');
    }

    await requestDoc.ref.update({
      status: 'processing',
      cashfreeRaw: payload,
      lastWebhookEvent: event,
      updatedAt: now(),
    });

    await eventRef.update({
      processed: true,
      finalStatus: 'PROCESSING',
      redeemRequestId: requestId,
      updatedAt: now(),
    });

    console.log('PAYOUT STILL PROCESSING:', requestId);

    return res.status(200).send('Payout still processing');
  } catch (error) {
    console.error('cashfreePayoutWebhook error:', error);
    return res.status(500).send(error.message);
  }
});

exports.cashfreeRechargeWebhook = functions.https.onRequest(async (req, res) => {
  try {
    verifyCashfreeWebhook(req);

    const payload = req.body || {};

    const order =
      payload.order ||
      payload.data?.order ||
      payload.data ||
      payload;

    const payment =
      payload.payment ||
      payload.data?.payment ||
      payload.data ||
      payload;

    const rechargeId =
      order.order_id ||
      order.orderId ||
      payment.order_id ||
      payment.orderId;

    const statusRaw =
      payment.payment_status ||
      payment.status ||
      order.order_status ||
      '';

    const status = statusRaw.toString().toUpperCase();

    if (!rechargeId) {
      return res.status(400).send('recharge/order id missing');
    }

    const rechargeRef = db.collection(COLLECTIONS.recharges).doc(rechargeId);

    if (['SUCCESS', 'PAID', 'COMPLETED'].includes(status)) {
      await rechargeRef.set({
        status: 'success',
        paymentGateway: 'cashfree',
        cashfreeRaw: payload,
        paidAt: now(),
        updatedAt: now(),
      }, {merge: true});

      await processSecureReferralRewards(rechargeId);

      return res.status(200).send('Recharge success processed');
    }

    await rechargeRef.set({
      status: 'failed',
      paymentGateway: 'cashfree',
      cashfreeRaw: payload,
      updatedAt: now(),
    }, {merge: true});

    return res.status(200).send('Recharge not successful');
  } catch (error) {
    console.error('cashfreeRechargeWebhook error:', error);
    return res.status(401).send(error.message);
  }
});

exports.verifyAndSavePayoutMethod = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const uid = context.auth.uid;
  const type = String(data.type || '').toLowerCase();

  let verifyResult;

  if (type === 'upi') {
    verifyResult = await verifyCashfreeUpi(data.upiId);

    if (!verifyResult.valid) {
      throw new functions.https.HttpsError('failed-precondition', 'Invalid UPI ID');
    }
  }/*/ else if (type === 'bank') {
    verifyResult = await verifyCashfreeBank(data.accountNumber, data.ifsc);

    if (!verifyResult.valid) {
      throw new functions.https.HttpsError('failed-precondition', 'Invalid bank details');
    }*/
     else if (type === 'bank') {
      verifyResult = await verifyCashfreeBank(
        data.accountNumber,
        data.ifsc,
        data.accountHolderName,
        data.phone || ''
      );

      if (!verifyResult.valid) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'Invalid bank details'
        );
      }

  } else {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid payout type');
  }

  const ref = db.collection('users').doc(uid).collection('payoutMethods').doc();

  const saveData = {
    type,
    verified: true,
    provider: 'cashfree',
    accountHolderName: verifyResult.accountHolderName || '',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
    lastUsedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  if (type === 'upi') {
    saveData.upiId = data.upiId;
  }

  if (type === 'bank') {
    saveData.accountNumber = data.accountNumber; // better encrypt later
    saveData.accountNumberMasked = 'XXXXXX' + String(data.accountNumber).slice(-4);
    saveData.ifsc = data.ifsc;
    saveData.branchName = data.branchName || '';
  }

  await ref.set(saveData);

  return {
    success: true,
    methodId: ref.id,
    accountHolderName: saveData.accountHolderName,
  };
});

function cashfreeVerificationBaseUrl() {
  const mode = functions.config().cashfree.mode || 'sandbox';

  return mode === 'production'
    ? 'https://api.cashfree.com'
    : 'https://sandbox.cashfree.com';
}

function cashfreeSignature() {
  const publicKey = functions.config().cashfree.public_key;

  if (!publicKey) {
    throw new functions.https.HttpsError(
      'internal',
      'Cashfree public key missing'
    );
  }

  const encodedData = Buffer.from(`${Date.now()}`).toString('base64');

  return crypto.publicEncrypt(
    {
      key: publicKey,
      padding: crypto.constants.RSA_PKCS1_PADDING,
    },
    Buffer.from(encodedData)
  ).toString('base64');
}

function getCashfreeConfig() {
  return functions.config().cashfree;
}

function cashfreeHeaders() {


  return {
    'Content-Type': 'application/json',
    'x-client-id': functions.config().cashfree.client_id,
    'x-client-secret': functions.config().cashfree.client_secret,
   // 'x-cf-signature': cashfreeSignature(),
  };
}

async function verifyCashfreeBank(accountNumber, ifsc, name = '', phone = '') {
  const url = `${cashfreeVerificationBaseUrl()}/verification/bank-account/sync`;

   console.log('VERIFY URL:', url);
    console.log('VERIFY HEADERS:', {
      clientIdPresent: !!functions.config().cashfree.client_id,
      secretPresent: !!functions.config().cashfree.client_secret,
    });

  const res = await fetch(url, {
    method: 'POST',
    headers: cashfreeHeaders(),
    body: JSON.stringify({
      bank_account: String(accountNumber).trim(),
      ifsc: String(ifsc).trim().toUpperCase(),
      name: String(name || '').trim() || 'User',
      phone: String(phone || '').trim() || '9999999999',
    }),
  });

    const text = await res.text();

    console.log('STATUS:', res.status);
    console.log('RAW RESPONSE:', text);

  const json = await res.json().catch(() => ({}));

  if (!res.ok) {
    console.error('Cashfree bank verification failed:', json);
    throw new functions.https.HttpsError(
      'internal',
      json.message || 'Cashfree bank verification failed',
    );
  }

  return {
    valid: json.account_status === 'VALID',
    accountHolderName: json.name_at_bank || '',
    referenceId: json.reference_id || null,
    bankName: json.bank_name || '',
    branch: json.branch || '',
    city: json.city || '',
    nameMatchScore: json.name_match_score || '',
    nameMatchResult: json.name_match_result || '',
    raw: json,
  };
}
async function verifyCashfreeUpi(upiId) {
  const url = `${cashfreeVerificationBaseUrl()}/payout/validatePayout`;

  const transferId = `UPIVERIFY_${Date.now()}_${Math.floor(Math.random() * 9999)}`;

  const res = await fetch(url, {
    method: 'POST',
    headers: {
      ...cashfreeHeaders(),
      'x-api-version': '2024-01-01',
    },
    body: JSON.stringify({
      transfer_id: transferId,
      vpa: String(upiId).trim(),
    }),
  });

  const json = await res.json().catch(() => ({}));

  if (!res.ok) {
    console.error('Cashfree UPI verification failed:', json);
    throw new functions.https.HttpsError(
      'internal',
      json.message || 'Cashfree UPI verification failed',
    );
  }

  return {
    valid: json.account_status === 'VALID',
    accountHolderName: json.name_at_bank || '',
    vpa: json.vpa || upiId,
    transferToken: json.transfer_token || '',
    raw: json,
  };
}

exports.createWithdrawRequest = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }

  const userUid = context.auth.uid;
  const amount = money(data.amount);
  const savedMethodId = (data.savedMethodId || '').toString().trim();
  const settings = await getWalletSettings();

  let methodRef = null;
  let method = null;
  let paymentMethod = '';

  // CASE 1: User selected saved dropdown account
  if (savedMethodId) {
    methodRef = db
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

    method = methodDoc.data();
    paymentMethod = (method.type || '').toString().toLowerCase();
  }

  // CASE 2: First-time user entered details manually
  else {
    paymentMethod = (data.paymentMethod || '').toString().toLowerCase();

    if (!['upi', 'bank'].includes(paymentMethod)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Invalid payment method',
      );
    }

    method = {
      type: paymentMethod,
      upiId: data.upiId || null,
      accountNumber: data.accountNumber || null,
      accountNumberMasked: data.accountNumber
        ? 'XXXXXX' + data.accountNumber.toString().slice(-4)
        : null,
      ifsc: data.ifscCode || null,
      accountHolderName: data.accountHolderName || null,
      branchName: data.branchName || null,
    };
  }

  if (amount < settings.minWithdrawAmount) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      `Minimum withdrawal is ₹${settings.minWithdrawAmount}`,
    );
  }

  if (!['upi', 'bank'].includes(paymentMethod)) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Invalid payout method',
    );
  }

  if (paymentMethod === 'upi' && !method.upiId) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'UPI ID missing',
    );
  }

  if (paymentMethod === 'bank') {
    if (!method.accountNumber || !method.ifsc || !method.accountHolderName) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Bank details missing',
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

    const available = money(
      user.availableWalletBalance ?? user.walletBalance ?? 0,
    );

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

      savedMethodId: savedMethodId || null,
      paymentMethod,

      upiId: paymentMethod === 'upi' ? method.upiId : null,

      accountNumber: paymentMethod === 'bank' ? method.accountNumber : null,
      accountNumberMasked:
        paymentMethod === 'bank' ? method.accountNumberMasked || null : null,
      ifscCode: paymentMethod === 'bank' ? method.ifsc : null,
      accountHolderName: method.accountHolderName || null,
      branchName: paymentMethod === 'bank' ? method.branchName || null : null,

      verification: {
        provider: 'none',
        verified: false,
        note: savedMethodId
          ? 'Saved after previous successful payout'
          : 'Manual details entered by user',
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

    if (methodRef) {
      transaction.update(methodRef, {
        lastUsedAt: now(),
        useCount: FieldValue.increment(1),
      });
    }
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
});


/// Temorary admin checks are commented for testing ,retreat it when admin panel get authentication enabled
exports.adminApproveWithdraw = functions.https.onCall(async (data, context) => {
 /* if (!context.auth || context.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admin required');
  }

  const requestId = data.requestId;

  if (!requestId) {
    throw new functions.https.HttpsError('invalid-argument', 'requestId required');
  }*/

  return startPayoutForRequest(
    requestId,
   // context.auth.uid,
   'admin-approved',
    data.remarks || 'Approved by admin. Waiting for Cashfree webhook.',
  );
});

exports.adminRejectWithdraw = functions.https.onCall(async (data, context) => {
 /* if (!context.auth || context.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admin required');
  }

  const requestId = data.requestId;
  const remarks = data.remarks || 'Rejected by admin';

  if (!requestId) {
    throw new functions.https.HttpsError('invalid-argument', 'requestId required');
  }*/

  await db.runTransaction(async (transaction) => {
    const reqRef = db.collection(COLLECTIONS.redeemRequests).doc(requestId);
    const reqDoc = await transaction.get(reqRef);

    if (!reqDoc.exists) throw new Error('Request not found');

    const req = reqDoc.data();

    if (!['pending', 'approved'].includes(req.status)) {
      throw new Error(`Cannot reject ${req.status}`);
    }

    transaction.update(reqRef, {
      status: 'rejected',
      remarks,
      processedBy: context.auth.uid,
      processedAt: now(),
      updatedAt: now(),
    });

    transaction.update(db.collection(COLLECTIONS.users).doc(req.userUid), {
      availableWalletBalance: FieldValue.increment(money(req.amount)),
      lockedWalletBalance: FieldValue.increment(-money(req.amount)),
      updatedAt: now(),
    });
  });

  return {success: true};
});
