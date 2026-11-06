'use strict';
const {name: APP_NAME} = require("../../app_branding.json");
/* eslint-disable require-jsdoc, no-control-regex */


const BULKPE_BASE_URL = "https://api.bulkpe.in/client";
const DEFAULT_TIMEOUT_MS = 25000;

class BulkpeApiError extends Error {
  constructor(message, options = {}) {
    super(message);
    this.name = "BulkpeApiError";
    this.httpStatus = options.httpStatus || null;
    this.providerResponded = options.providerResponded === true;
    this.ambiguous = options.ambiguous === true;
    this.providerMessage = options.providerMessage || null;
  }
}

function text(value, maxLength = 240) {
  return String(value ?? "")
      .replace(/[\u0000-\u001F\u007F]/g, " ")
      .replace(/\s+/g, " ")
      .trim()
      .slice(0, maxLength);
}

function moneyOrNull(value) {
  if (value === null || value === undefined || value === "") return null;
  const parsed = Number(value);
  if (!Number.isFinite(parsed)) return null;
  return Math.round(parsed * 100) / 100;
}

function responseData(payload) {
  if (payload && typeof payload.data === "object" && payload.data !== null) {
    return payload.data;
  }
  return payload && typeof payload === "object" ? payload : {};
}

function normalizePayoutResponse(payload) {
  const root = payload && typeof payload === "object" ? payload : {};
  const data = responseData(root);
  const statusCandidate =
    data.trx_status ??
    data.transaction_status ??
    data.status ??
    (typeof root.status === "string" ? root.status : "");
  const providerStatus = text(statusCandidate, 32).toUpperCase();

  return {
    providerStatus,
    referenceId: text(data.reference_id ?? root.reference_id, 120),
    transactionId: text(
        data.transaction_id ?? data.transcation_id ?? root.transaction_id,
        120,
    ),
    utr: text(data.utr ?? data.bank_reference ?? root.utr, 120),
    amount: moneyOrNull(data.amount ?? root.amount),
    charge: moneyOrNull(data.charge ?? root.charge),
    gst: moneyOrNull(data.gst ?? root.gst),
    paymentMode: text(data.payment_mode ?? root.payment_mode, 32).toUpperCase(),
    message: text(
        data.trx_message ?? data.message ?? root.message ?? root.error,
        500,
    ),
    createdAt: text(data.createdAt ?? data.created_at, 80),
    updatedAt: text(data.updatedAt ?? data.updated_at, 80),
    providerAccepted: root.status === true || Number(root.statusCode) === 200,
    statusCode: Number(root.statusCode || 0) || null,
  };
}

function sanitizePayoutResponse(payload) {
  const normalized = normalizePayoutResponse(payload);
  return {
    providerStatus: normalized.providerStatus || null,
    referenceId: normalized.referenceId || null,
    transactionId: normalized.transactionId || null,
    utr: normalized.utr || null,
    amount: normalized.amount,
    charge: normalized.charge,
    gst: normalized.gst,
    paymentMode: normalized.paymentMode || null,
    message: normalized.message || null,
    createdAt: normalized.createdAt || null,
    updatedAt: normalized.updatedAt || null,
    statusCode: normalized.statusCode,
  };
}

function parseJson(textBody) {
  if (!textBody) return {};
  try {
    return JSON.parse(textBody);
  } catch (_) {
    return {message: text(textBody, 500)};
  }
}

function createBulkpeClient({
  apiKey,
  fetchImpl = global.fetch,
  timeoutMs,
} = {}) {
  const token = text(apiKey, 4096);
  if (!token) {
    throw new BulkpeApiError("Bulkpe API key is not configured.");
  }
  if (typeof fetchImpl !== "function") {
    throw new BulkpeApiError("HTTP client is unavailable.");
  }

  const requestTimeout = Math.max(
      1000,
      Number(timeoutMs || DEFAULT_TIMEOUT_MS),
  );

  async function request(path, {method = "POST", body, operation} = {}) {
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), requestTimeout);
    let response;

    try {
      response = await fetchImpl(`${BULKPE_BASE_URL}${path}`, {
        method,
        headers: {
          "Authorization": `Bearer ${token}`,
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: body === undefined ? undefined : JSON.stringify(body),
        signal: controller.signal,
      });
    } catch (error) {
      const timedOut = error?.name === "AbortError";
      throw new BulkpeApiError(
        timedOut ?
          "Bulkpe request timed out." :
          "Bulkpe could not be reached.",
        {
          providerResponded: false,
          ambiguous: operation === "initiate",
        },
      );
    } finally {
      clearTimeout(timeout);
    }

    const payload = parseJson(await response.text());
    if (!response.ok) {
      const providerMessage = text(
          payload?.data?.message ?? payload?.message ?? payload?.error,
          500,
      );
      throw new BulkpeApiError(
          providerMessage || `Bulkpe returned HTTP ${response.status}.`,
          {
            httpStatus: response.status,
            providerResponded: true,
            ambiguous: operation === "initiate" && response.status >= 500,
            providerMessage,
          },
      );
    }

    const logicalStatus = Number(payload?.statusCode || 0) || null;
    if (payload?.status === false || (logicalStatus && logicalStatus >= 400)) {
      const providerMessage = text(
          payload?.data?.message ?? payload?.message ?? payload?.error,
          500,
      );
      throw new BulkpeApiError(
          providerMessage || "Bulkpe rejected the request.",
          {
            httpStatus: logicalStatus,
            providerResponded: true,
            ambiguous: operation === "initiate" && logicalStatus >= 500,
            providerMessage,
          },
      );
    }

    return payload;
  }

  return {
    async initiatePayout(input) {
      const paymentMode = text(input.paymentMode, 16).toUpperCase();
      const body = {
        amount: moneyOrNull(input.amount),
        payment_mode: paymentMode,
        reference_id: text(input.referenceId, 120),
        transaction_note: text(
            input.transactionNote || `${APP_NAME} withdrawal`,
            120,
        ),
        beneficiaryName: text(input.beneficiaryName, 80),
      };

      if (paymentMode === "UPI") {
        body.upi = text(input.upi, 256).toLowerCase();
      } else {
        body.account_number = text(input.accountNumber, 24);
        body.ifsc = text(input.ifsc, 11).toUpperCase();
      }

      return request("/initiatepayout", {
        operation: "initiate",
        body,
      });
    },

    async fetchStatus({referenceId, transactionId}) {
      const body = transactionId ?
        {transaction_id: text(transactionId, 120)} :
        {reference_id: text(referenceId, 120)};
      return request("/fetchStatus", {
        operation: "status",
        body,
      });
    },

    async fetchBalance() {
      return request("/fetchBalance", {
        operation: "balance",
        method: "GET",
      });
    },
  };
}

module.exports = {
  BULKPE_BASE_URL,
  BulkpeApiError,
  createBulkpeClient,
  normalizePayoutResponse,
  sanitizePayoutResponse,
};
