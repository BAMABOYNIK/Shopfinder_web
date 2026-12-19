"use strict";

const {test} = require("node:test");
const assert = require("node:assert/strict");
const {getEffectiveProductQuota, isListedProduct} =
  require("../product_quota_policy");

const now = Date.UTC(2026, 9, 23);
const future = {toMillis: () => now + 86400000};
const past = {toMillis: () => now - 86400000};
const paid = {activePackageId: "paid", packageStatus: "active",
  packageExpiryDate: future, categoryLimits: {All: "200"}};

test("new shop gets exactly five free slots", () => {
  assert.deepEqual(getEffectiveProductQuota({}, now),
      {limit: 5, hasPaidPlan: false});
});

test("missing or zero limits never mean unlimited", () => {
  assert.equal(getEffectiveProductQuota({...paid, categoryLimits: {}}, now).limit, 5);
  assert.equal(getEffectiveProductQuota({...paid, categoryLimits: {All: 0}}, now).limit, 5);
});

test("valid paid package grants its own All limit", () => {
  assert.deepEqual(getEffectiveProductQuota(paid, now),
      {limit: 200, hasPaidPlan: true});
});

test("inactive or expired plans return to five slots", () => {
  assert.equal(getEffectiveProductQuota({...paid, packageStatus: "inactive"}, now).limit, 5);
  assert.equal(getEffectiveProductQuota({...paid, packageExpiryDate: past}, now).limit, 5);
  assert.equal(getEffectiveProductQuota({...paid, activePackageId: ""}, now).limit, 5);
});

test("soft-deleted products do not occupy product slots", () => {
  assert.equal(isListedProduct({is_deleted: true}), false);
  assert.equal(isListedProduct({isDeleted: true}), false);
  assert.equal(isListedProduct({is_deleted: false}), true);
});
