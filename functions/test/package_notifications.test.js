"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const {rechargeEvents, expiryEvent, createOnce} = require("../package_notification_events");
const paid = {status: "success", paymentStatus: "captured", amount: 500};

test("pending and unverified payments do not announce success", () => {
  assert.deepEqual(rechargeEvents({status: "pending"}), []);
  assert.deepEqual(rechargeEvents({status: "success"}), []);
  assert.deepEqual(rechargeEvents({paymentStatus: "captured"}), []);
});
test("captured payment and activation are separate notifications", () => {
  assert.deepEqual(rechargeEvents({...paid, activationStatus: "processing"}).map(e => e.type), ["recharge_success"]);
  const events = rechargeEvents({...paid, activationStatus: "activated"}, "Premium");
  assert.deepEqual(events.map(e => e.type), ["recharge_success", "package_activated"]);
  assert.match(events[0].message, /₹500/);
  assert.match(events[1].message, /Premium/);
});
test("activation failure does not call a captured payment unsuccessful", () => {
  const events = rechargeEvents({...paid, activationStatus: "failed"});
  assert.deepEqual(events.map(e => e.type), ["recharge_success", "package_activation_failed"]);
  assert.match(events[1].message, /Do not pay again/);
  assert.equal(rechargeEvents({paymentStatus: "amount_mismatch"})[0].type, "recharge_review");
  assert.equal(rechargeEvents({status: "failed"})[0].type, "recharge_failed");
});
test("expiry boundary, renewal, inactive and absent timestamps", () => {
  const now = 1000000000;
  const shop = (offset, packageStatus = "active") => ({packageStatus, packageExpiryDate: {toMillis: () => now + offset}});
  assert.equal(expiryEvent(shop(3 * 86400000), now).type, "package_expiring");
  assert.equal(expiryEvent(shop(3 * 86400000 + 1), now), null);
  assert.equal(expiryEvent(shop(0), now).type, "package_expired");
  assert.equal(expiryEvent(shop(-1), now).type, "package_expired");
  assert.equal(expiryEvent(shop(0, "inactive"), now), null);
  assert.equal(expiryEvent({packageStatus: "active"}, now), null);
});
test("retry creates only one inbox record and preserves read state", async () => {
  const records = new Map();
  const tx = {get: async ref => ({exists: records.has(ref)}), create: (ref, data) => records.set(ref, data)};
  assert.equal(await createOnce(tx, "event", {isRead: false}), true);
  records.get("event").isRead = true;
  assert.equal(await createOnce(tx, "event", {isRead: false}), false);
  assert.equal(records.size, 1);
  assert.equal(records.get("event").isRead, true);
});

test("deduplication receipt survives deleting the inbox notification", async () => {
  const records = new Map();
  const tx = {get: async ref => ({exists: records.has(ref)}), create: (ref, data) => records.set(ref, data)};
  const notificationRef = {id: "notification"};
  const receipt = {id: "receipt"};
  assert.equal(await createOnce(tx, notificationRef, {isRead: false}, receipt), true);
  records.delete(notificationRef);
  assert.equal(await createOnce(tx, notificationRef, {isRead: false}, receipt), false);
  assert.equal(records.has(notificationRef), false);
});
