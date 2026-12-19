/* eslint-disable require-jsdoc */
"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");

const {
  BulkpeApiError,
  createBulkpeClient,
  normalizePayoutResponse,
  sanitizePayoutResponse,
} = require("../payments/providers/bulkpe");

function jsonResponse(status, body) {
  return {
    ok: status >= 200 && status < 300,
    status,
    async text() {
      return JSON.stringify(body);
    },
  };
}

test(
    "normalizes Bulkpe response without beneficiary account data",
    () => {
      const payload = {
        status: true,
        statusCode: 200,
        data: {
          reference_id: "SFWabc12345",
          transaction_id: "TRAREF001",
          status: "PENDING",
          amount: 100,
          account_number: "1234567890",
          ifsc: "ABCD0123456",
          message: "Transaction Initiated!",
        },
      };

      const normalized = normalizePayoutResponse(payload);
      assert.equal(normalized.providerStatus, "PENDING");
      assert.equal(normalized.referenceId, "SFWabc12345");
      assert.equal(normalized.amount, 100);

      const sanitized = sanitizePayoutResponse(payload);
      assert.equal(sanitized.account_number, undefined);
      assert.equal(sanitized.ifsc, undefined);
    },
);

test("initiates an IMPS payout with bearer authentication", async () => {
  let observed;
  const client = createBulkpeClient({
    apiKey: "test-token",
    fetchImpl: async (url, options) => {
      observed = {url, options};
      return jsonResponse(200, {
        status: true,
        data: {status: "SUCCESS", transaction_id: "TRAREF002"},
      });
    },
  });

  await client.initiatePayout({
    amount: 250,
    paymentMode: "IMPS",
    referenceId: "SFWrequest001",
    transactionNote: "ShopFinder withdrawal WD-1",
    beneficiaryName: "Test User",
    accountNumber: "1234567890",
    ifsc: "ABCD0123456",
  });

  assert.equal(
      observed.url,
      "https://api.bulkpe.in/client/initiatepayout",
  );
  assert.equal(observed.options.headers.Authorization, "Bearer test-token");
  const body = JSON.parse(observed.options.body);
  assert.equal(body.payment_mode, "IMPS");
  assert.equal(body.reference_id, "SFWrequest001");
  assert.equal(body.account_number, "1234567890");
  assert.equal(body.ifsc, "ABCD0123456");
  assert.equal(body.upi, undefined);
});

test("sends only the UPI destination for a UPI payout", async () => {
  let body;
  const client = createBulkpeClient({
    apiKey: "test-token",
    fetchImpl: async (_url, options) => {
      body = JSON.parse(options.body);
      return jsonResponse(200, {
        status: true,
        data: {status: "PENDING"},
      });
    },
  });

  await client.initiatePayout({
    amount: 100,
    paymentMode: "UPI",
    referenceId: "SFWrequest002",
    beneficiaryName: "UPI User",
    upi: "person@bank",
  });

  assert.equal(body.upi, "person@bank");
  assert.equal(body.account_number, undefined);
  assert.equal(body.ifsc, undefined);
});

test("marks an initiation network error as ambiguous", async () => {
  const client = createBulkpeClient({
    apiKey: "test-token",
    fetchImpl: async () => {
      throw new Error("connection reset");
    },
  });

  await assert.rejects(
      client.initiatePayout({
        amount: 100,
        paymentMode: "UPI",
        referenceId: "SFWrequest003",
        beneficiaryName: "UPI User",
        upi: "person@bank",
      }),
      (error) => {
        assert.ok(error instanceof BulkpeApiError);
        assert.equal(error.providerResponded, false);
        assert.equal(error.ambiguous, true);
        return true;
      },
  );
});

test("captures a definite authentication rejection", async () => {
  const client = createBulkpeClient({
    apiKey: "bad-token",
    fetchImpl: async () => jsonResponse(401, {
      status: false,
      message: "You Dont Have Access",
    }),
  });

  await assert.rejects(
      client.fetchStatus({referenceId: "SFWrequest004"}),
      (error) => {
        assert.equal(error.httpStatus, 401);
        assert.equal(error.providerResponded, true);
        assert.equal(error.ambiguous, false);
        return true;
      },
  );
});

test("treats an HTTP 200 logical rejection as a definite failure", async () => {
  const client = createBulkpeClient({
    apiKey: "bad-token",
    fetchImpl: async () => jsonResponse(200, {
      status: false,
      statusCode: 401,
      message: "You Dont Have Access",
    }),
  });

  await assert.rejects(
      client.fetchStatus({referenceId: "SFWrequest005"}),
      (error) => {
        assert.equal(error.httpStatus, 401);
        assert.equal(error.providerResponded, true);
        assert.equal(error.ambiguous, false);
        return true;
      },
  );
});
