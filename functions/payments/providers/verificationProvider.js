"use strict";

const crypto = require("crypto");
const functions = require("firebase-functions");

const BULKPE_BANK_VERIFICATION_URL =
  "https://api.bulkpe.in/client/bankVerificationSync";
const REQUEST_TIMEOUT_MS = 20000;

/**
 * Reads the Bulkpe token from an environment variable first.
 * Firebase runtime configuration remains as a compatibility fallback.
 *
 * Never expose the token to Flutter or store it in Firestore.
 *
 * @return {{apiToken: string}}
 */
function bulkpeConfig() {
  const legacyConfig = functions.config().bulkpe || {};

  const apiToken = String(
      process.env.BULKPE_API_TOKEN ||
      legacyConfig.api_token ||
      legacyConfig.token ||
      "",
  ).trim();

  if (!apiToken) {
    const error = new functions.https.HttpsError(
        "failed-precondition",
        "Bulkpe bank-verification credentials are not configured.",
    );

    // No provider call was made, so release the verification fee.
    error.providerResponded = false;
    throw error;
  }

  return {apiToken};
}

/**
 * Creates a unique and non-sensitive reference for Bulkpe.
 *
 * @return {string} Unique reference ID.
 */
function createReferenceId() {
  const time = Date.now().toString(36).toUpperCase();
  const random = crypto.randomBytes(6).toString("hex").toUpperCase();

  return `SFV${time}${random}`;
}

/**
 * @param {*} value Any value.
 * @return {string} Trimmed string.
 */
function cleanString(value) {
  return String(value == null ? "" : value).trim();
}

/**
 * @param {*} value Any value.
 * @return {string|null} Trimmed string or null.
 */
function optionalString(value) {
  const result = cleanString(value);
  return result || null;
}

/**
 * @param {*} value Provider status value.
 * @return {boolean} Whether the value is true.
 */
function isTrue(value) {
  return value === true ||
    cleanString(value).toLowerCase() === "true";
}

/**
 * Sends a bank-verification request to Bulkpe.
 *
 * providerResponded is set to false for configuration, network,
 * authentication, rate-limit and server failures. The existing withdrawal
 * system will then release the reserved verification fee.
 *
 * @param {Object} body Bulkpe request body.
 * @return {Promise<Object>} Bulkpe JSON response.
 */
async function requestBulkpe(body) {
  const {apiToken} = bulkpeConfig();

  const controller = new AbortController();

  const timeout = setTimeout(
      () => controller.abort(),
      REQUEST_TIMEOUT_MS,
  );

  let response;

  try {
    response = await fetch(
        BULKPE_BANK_VERIFICATION_URL,
        {
          method: "POST",

          headers: {
            "Authorization": `Bearer ${apiToken}`,
            "Content-Type": "application/json",
            "Accept": "application/json",
          },

          body: JSON.stringify(body),

          signal: controller.signal,
        },
    );
  } catch (cause) {
    console.error(
        "[Bulkpe] Bank verification request failed:",
        cause.name,
    );

    const error = new functions.https.HttpsError(
        "unavailable",
        "Bulkpe bank verification is temporarily unavailable. Please retry.",
    );

    error.providerResponded = false;

    throw error;
  } finally {
    clearTimeout(timeout);
  }

  let responseText;

  try {
    responseText = await response.text();
  } catch (_) {
    const error = new functions.https.HttpsError(
        "unavailable",
        "Bulkpe bank verification response could not be read.",
    );

    error.providerResponded = false;
    error.providerStatus = response.status;

    throw error;
  }

  let json;

  try {
    json = responseText
      ? JSON.parse(responseText)
      : {};
  } catch (_) {
    const error = new functions.https.HttpsError(
        "unavailable",
        "Bulkpe returned an unreadable bank-verification response.",
    );

    error.providerResponded = false;
    error.providerStatus = response.status;

    throw error;
  }

  if (!response.ok) {
    console.error(
        "[Bulkpe] Bank verification HTTP error:",
        response.status,
    );

    const error = new functions.https.HttpsError(
      response.status === 429
        ? "resource-exhausted"
        : "unavailable",

      response.status === 429
        ? "Bulkpe verification limit reached. Please retry later."
        : "Bulkpe bank verification could not be completed. Please retry.",
    );

    /*
     * Authentication errors, rate limits and server errors should
     * not charge the user a verification fee.
     */
    error.providerResponded = false;
    error.providerStatus = response.status;

    throw error;
  }

  return json && typeof json === "object"
    ? json
    : {};
}

/**
 * Verifies a bank account using Bulkpe's synchronous penny-drop API.
 *
 * User-entered name matching is not required. The account-holder name
 * returned by the bank becomes the saved verified beneficiary name.
 *
 * @param {Object} values Verification values.
 * @param {string} values.accountNumber Bank account number.
 * @param {string} values.ifsc Bank IFSC.
 * @return {Promise<Object>} Normalized verification result.
 */
async function verifyBankAccount({
  accountNumber,
  ifsc,
}) {
  const cleanAccountNumber =
    cleanString(accountNumber).replace(/\s+/g, "");

  const cleanIfsc =
    cleanString(ifsc).toUpperCase();

  if (!/^\d{6,24}$/.test(cleanAccountNumber)) {
    throw new functions.https.HttpsError(
        "invalid-argument",
        "Invalid bank account number.",
    );
  }

  if (!/^[A-Z]{4}0[A-Z0-9]{6}$/.test(cleanIfsc)) {
    throw new functions.https.HttpsError(
        "invalid-argument",
        "Invalid IFSC code format.",
    );
  }

  const requestedReference = createReferenceId();

  const json = await requestBulkpe({
    reference_id: requestedReference,
    account_number: cleanAccountNumber,
    ifsc: cleanIfsc,
  });

  const data =
    json.data && typeof json.data === "object"
      ? json.data
      : {};

  const status =
    cleanString(data.status).toUpperCase();

  const accountHolderName =
    cleanString(data.account_holder_name);

  const returnedAccountNumber =
    cleanString(
        data.beneAccNum ||
        data.account_number,
    ).replace(/\s+/g, "");

  const returnedIfsc =
    cleanString(
        data.beneIfscCode ||
        data.ifsc,
    ).toUpperCase();

  const accountMatches =
    !returnedAccountNumber ||
    returnedAccountNumber === cleanAccountNumber;

  const ifscMatches =
    !returnedIfsc ||
    returnedIfsc === cleanIfsc;

  const topLevelAccepted =
    isTrue(json.status) &&
    (
      !json.statusCode ||
      Number(json.statusCode) === 200
    );

  /*
   * This is a Bulkpe service or authorization rejection,
   * not a confirmed invalid bank account.
   *
   * Release the reserved verification fee.
   */
  if (!topLevelAccepted && !status) {
    const error = new functions.https.HttpsError(
        "unavailable",
        "Bulkpe bank verification could not be completed. Please retry.",
    );

    error.providerResponded = false;

    throw error;
  }

  /*
   * Fail closed.
   *
   * A beneficiary is verified only when:
   * 1. Bulkpe accepted the request.
   * 2. Bank verification status is SUCCESS.
   * 3. Bank returned an account-holder name.
   * 4. Returned account and IFSC match the request.
   */
  const valid =
    topLevelAccepted &&
    status === "SUCCESS" &&
    accountHolderName.length >= 2 &&
    accountMatches &&
    ifscMatches;

  return {
    valid,

    accountStatus:
      status || null,

    /*
     * Save the submitted account and IFSC.
     *
     * Bulkpe-returned values are only used to confirm that the
     * response belongs to the requested beneficiary.
     */
    accountNumber:
      cleanAccountNumber,

    ifsc:
      cleanIfsc,

    accountHolderName,

    bankName:
      optionalString(
          data.bank_name ||
          data.bankName,
      ),

    branch:
      optionalString(
          data.branch ||
          data.branch_name,
      ),

    utr:
      optionalString(data.utr),

    reference:
      optionalString(
          data.reference_id ||
          data.transaction_id ||
          requestedReference,
      ),

    provider:
      "bulkpe",
  };
}

/**
 * Bulkpe verification provider.
 */
const bulkpeProvider = {
  name: "bulkpe",

  async verifyBank({
    accountNumber,
    ifsc,
  }) {
    return verifyBankAccount({
      accountNumber,
      ifsc,
    });
  },

  async verifyUpi() {
    const error = new functions.https.HttpsError(
        "unimplemented",
        "UPI verification is not enabled. Add a bank account instead.",
    );

    /*
     * No provider verification occurred, so do not charge
     * the verification fee.
     */
    error.providerResponded = false;

    throw error;
  },
};

/**
 * Returns the selected verification provider.
 *
 * @param {Object} settings Wallet settings.
 * @return {Object} Installed provider.
 */
function getVerificationProvider(settings = {}) {
  let selected = cleanString(
      settings.verificationProvider ||
      "bulkpe",
  ).toLowerCase();

  /*
   * Cashfree verification has been removed.
   *
   * Treat the old Firestore value as a temporary migration alias.
   * This ensures that Bulkpe is used even before the Firestore
   * wallet setting is changed from cashfree to bulkpe.
   */
  if (selected === "cashfree") {
    selected = "bulkpe";
  }

  if (selected === "bulkpe") {
    return bulkpeProvider;
  }

  throw new functions.https.HttpsError(
      "failed-precondition",
      `Verification provider "${selected}" is not installed.`,
  );
}

module.exports = {
  getVerificationProvider,
};