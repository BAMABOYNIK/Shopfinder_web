'use strict';



const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const functions = require('firebase-functions');

/**
 * ============================================================
 * CASHFREE SECURE ID VERIFICATION PROVIDER
 * ============================================================
 *
 * Auth:
 * - x-client-id
 * - x-client-secret
 * - x-cf-signature
 *
 * x-cf-signature is generated using Cashfree's Public Key
 * configured in Firebase Functions.
 *
 * Bank verification:
 * - No name matching.
 * - Account must return VALID.
 * - Cashfree's returned bank-side details take priority.
 */


/**
 * ============================================================
 * CONFIG
 * ============================================================
 */

function cashfreeConfig() {
  const config = functions.config().cashfree || {};

  const clientId =
    String(config.client_id || '').trim();

  const clientSecret =
    String(config.client_secret || '').trim();

  const mode =
    String(config.mode || 'sandbox')
      .trim()
      .toLowerCase();

 /* const publicKey =
    String(config.public_key || '')
      .replace(/\\n/g, '\n')
      .trim();*/

   const publicKeyPath = path.join(
     __dirname,
     '../../accountId_1910111_public_key.pem',
   );

   if (!fs.existsSync(publicKeyPath)) {
     throw new functions.https.HttpsError(
       'failed-precondition',
       'Cashfree public key PEM file not found.',
     );
   }

   const publicKey = fs.readFileSync(
     publicKeyPath,
     'utf8',
   ).trim();

  if (!clientId || !clientSecret) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'Cashfree Secure ID credentials are not configured.',
    );
  }

  if (!publicKey) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'Cashfree Secure ID public key is not configured.',
    );
  }

  return {
    clientId,
    clientSecret,
    mode,
    publicKey,
  };
}


/**
 * ============================================================
 * BASE URL
 * ============================================================
 */

function cashfreeBaseUrl() {
  const {mode} = cashfreeConfig();

  return mode === 'production'
    ? 'https://api.cashfree.com'
    : 'https://sandbox.cashfree.com';
}


/**
 * ============================================================
 * X-CF-SIGNATURE
 * ============================================================
 *
 * Cashfree Public Key authentication:
 *
 * clientId.timestamp
 *       ↓
 * RSA encrypt using Cashfree public key
 *       ↓
 * Base64
 *
 */

function generateCashfreeSignature() {
  const {
    clientId,
    publicKey,
  } = cashfreeConfig();

  const timestamp =
    Math.floor(Date.now() / 1000);

  const message =
    `${clientId}.${timestamp}`;

  let encrypted;

  try {
    encrypted = crypto.publicEncrypt(
      {
        key: publicKey,

        /*
         * Cashfree's public-key flow uses RSA encryption.
         *
         * PKCS#1 v1.5 is used here.
         */
        padding:
          crypto.constants.RSA_PKCS1_OAEP_PADDING,
      },

      Buffer.from(message, 'utf8'),
    );
  } catch (error) {
    console.error(
      '[Cashfree] Signature generation failed:',
      error,
    );

    throw new functions.https.HttpsError(
      'failed-precondition',
      'Unable to generate Cashfree request signature.',
    );
  }

  return encrypted.toString('base64');
}


/**
 * ============================================================
 * HEADERS
 * ============================================================
 */

function cashfreeHeaders() {
  const {
    clientId,
    clientSecret,
  } = cashfreeConfig();

  return {
    'Content-Type': 'application/json',

    'x-client-id':
      clientId,

    'x-client-secret':
      clientSecret,

    'x-cf-signature':
      generateCashfreeSignature(),

    'x-api-version':
      '2024-01-01',
  };
}


/**
 * ============================================================
 * REQUEST HELPER
 * ============================================================
 */

async function requestJson(url, body) {
  let response;

  try {
    response = await fetch(url, {
      method: 'POST',

      headers:
        cashfreeHeaders(),

      body:
        JSON.stringify(body),
    });
  } catch (error) {
    console.error(
      '[Cashfree] Network error:',
      error,
    );

    error.providerResponded = false;

    throw error;
  }

  const text =
    await response.text();

  let json = {};

  try {
    json =
      text
        ? JSON.parse(text)
        : {};
  } catch (_) {
    json = {
      message:
        text ||
        'Invalid response received from Cashfree.',
    };
  }

  if (!response.ok) {
    console.error(
      '[Cashfree] API error:',
      {
        status:
          response.status,

        response:
          json,
      },
    );

    const message =
      json.message ||
      json.error ||
      `Cashfree verification returned HTTP ${response.status}.`;

    const error =
      new functions.https.HttpsError(
        response.status >= 500
          ? 'unavailable'
          : 'failed-precondition',

        message,
      );

    error.providerResponded = true;

    error.providerStatus =
      response.status;

    throw error;
  }

  return json;
}


/**
 * ============================================================
 * BANK ACCOUNT VERIFICATION
 * ============================================================
 */

async function verifyBankAccount({
  accountNumber,
  ifsc,
  accountHolderName,
  phone,
}) {
  const cleanAccountNumber =
    String(accountNumber || '')
      .trim();

  const cleanIfsc =
    String(ifsc || '')
      .trim()
      .toUpperCase();

  const cleanHolderName =
    String(accountHolderName || '')
      .trim();

  const cleanPhone =
    String(phone || '')
      .trim();


  if (!cleanAccountNumber) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Bank account number is required.',
    );
  }


  if (!/^\d{6,24}$/.test(cleanAccountNumber)) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Invalid bank account number.',
    );
  }


  if (!cleanIfsc) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'IFSC code is required.',
    );
  }


  if (
    !/^[A-Z]{4}0[A-Z0-9]{6}$/
      .test(cleanIfsc)
  ) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Invalid IFSC code format.',
    );
  }


  /**
   * ----------------------------------------------------------
   * REQUEST BODY
   * ----------------------------------------------------------
   */

  const requestBody = {
    bank_account:
      cleanAccountNumber,

    ifsc:
      cleanIfsc,
  };


  /*
   * We are not using the name to decide whether
   * verification succeeds.
   *
   * It can still be sent to Cashfree if available.
   */

  if (cleanHolderName) {
    requestBody.name =
      cleanHolderName;
  }


  if (cleanPhone) {
    requestBody.phone =
      cleanPhone;
  }


  /**
   * ----------------------------------------------------------
   * CASHFREE BAV
   * ----------------------------------------------------------
   */

  const json =
    await requestJson(
      `${cashfreeBaseUrl()}/verification/bank-account/sync`,
      requestBody,
    );


  /**
   * ----------------------------------------------------------
   * STATUS
   * ----------------------------------------------------------
   */

  const accountStatus =
    String(
      json.account_status ||
      json.accountStatus ||
      '',
    )
      .trim()
      .toUpperCase();


  const valid =
    accountStatus === 'VALID';


  /**
   * ----------------------------------------------------------
   * VERIFIED VALUES
   * ----------------------------------------------------------
   */

  const verifiedHolderName =
    String(
      json.name_at_bank ||
      json.nameAtBank ||
      cleanHolderName ||
      '',
    ).trim();


  const verifiedIfsc =
    String(
      json.ifsc ||
      cleanIfsc ||
      '',
    )
      .trim()
      .toUpperCase();


  const verifiedAccountNumber =
    String(
      json.bank_account ||
      json.bankAccount ||
      cleanAccountNumber ||
      '',
    ).trim();


  const reference =
    json.reference_id ||
    json.verification_id ||
    json.ref_id ||
    json.bvRefId ||
    null;


  return {
    valid,

    accountStatus:
      accountStatus || null,

    accountNumber:
      verifiedAccountNumber,

    ifsc:
      verifiedIfsc,

    accountHolderName:
      verifiedHolderName,

    bankName:
      json.bank_name ||
      json.bankName ||
      null,

    branch:
      json.branch ||
      json.branch_name ||
      json.branchName ||
      null,

    utr:
      json.utr ||
      null,

    reference,

    provider:
      'cashfree',

    raw:
      json,
  };
}


/**
 * ============================================================
 * PROVIDER
 * ============================================================
 */

const cashfreeProvider = {
  name:
    'cashfree',


  async verifyBank({
    accountNumber,
    ifsc,
    accountHolderName,
    phone,
  }) {
    return verifyBankAccount({
      accountNumber,
      ifsc,
      accountHolderName,
      phone,
    });
  },


  async verifyUpi() {
    throw new functions.https.HttpsError(
      'unimplemented',
      'Cashfree Secure ID UPI verification is not configured yet.',
    );
  },
};


/**
 * ============================================================
 * PROVIDER SELECTOR
 * ============================================================
 */

function getVerificationProvider(
  settings = {},
) {
  const selected =
    String(
      settings.verificationProvider ||
      'cashfree',
    )
      .trim()
      .toLowerCase();


  if (
    selected === 'cashfree'
  ) {
    return cashfreeProvider;
  }


  throw new functions.https.HttpsError(
    'failed-precondition',
    `Verification provider "${selected}" is not installed.`,
  );
}


/**
 * ============================================================
 * EXPORT
 * ============================================================
 */

module.exports = {
  getVerificationProvider,
};
