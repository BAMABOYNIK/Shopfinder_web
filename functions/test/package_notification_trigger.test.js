"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

function loadTrigger(recharge, ownerId = "user-a") {
  const records = new Map([
    ["recharges/r1", recharge],
    ["shops/s1", {ownerId}],
    ["packages/p1", {name: "Premium"}],
  ]);
  function ref(p) {
    return {path: p, id: p.split("/").pop(), collection: name => ({doc: id => ref(`${p}/${name}/${id}`)})};
  }
  const db = {
    collection: name => ({doc: id => ref(`${name}/${id}`)}),
    async runTransaction(fn) {
      const pending = [];
      let wrote = false;
      const result = await fn({
        async get(reference) {
          assert.equal(wrote, false, "all reads precede writes");
          return {exists: records.has(reference.path), data: () => records.get(reference.path)};
        },
        create(reference, value) {
          wrote = true;
          assert.equal(records.has(reference.path), false);
          pending.push([reference.path, value]);
        },
      });
      pending.forEach(([key, value]) => records.set(key, value));
      return result;
    },
  };
  const firestore = () => db;
  firestore.FieldValue = {serverTimestamp: () => "server-time"};
  const functions = {
    runWith: () => functions,
    firestore: {document: pattern => {
      assert.equal(pattern, "recharges/{rechargeId}");
      return {onWrite: handler => handler};
    }},
    pubsub: {schedule: () => ({timeZone: () => ({onRun: handler => handler})})},
  };
  const exported = {};
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../package_notifications.js"), "utf8"), {
    exports: exported,
    require: name => name === "firebase-functions" ? functions : name === "firebase-admin" ? {firestore} : require("../package_notification_events"),
  });
  return {records, trigger: () => exported.notifyRechargeStatus({after: {exists: true, ref: ref("recharges/r1")}}, {params: {rechargeId: "r1"}})};
}

test("real trigger writes both notifications to the verified owner, only once", async () => {
  const app = loadTrigger({status: "success", paymentStatus: "captured", activationStatus: "activated", ownerId: "user-a", shopId: "s1", packageId: "p1", amount: 500});
  await app.trigger();
  const notifications = () => [...app.records.keys()].filter(k => k.startsWith("users/"));
  assert.equal(notifications().length, 2);
  assert.ok(notifications().every(k => k.startsWith("users/user-a/notifications/")));
  app.records.get(notifications()[0]).isRead = true;
  await app.trigger();
  assert.equal(notifications().length, 2);
  assert.equal(app.records.get(notifications()[0]).isRead, true);
});
test("owner mismatch and unconfirmed recharge generate no notifications", async () => {
  const recharge = {status: "success", paymentStatus: "captured", ownerId: "user-a", shopId: "s1"};
  const mismatch = loadTrigger(recharge, "user-b");
  await mismatch.trigger();
  assert.equal([...mismatch.records.keys()].some(k => k.startsWith("users/")), false);
  const pending = loadTrigger({...recharge, status: "pending", paymentStatus: "created"});
  await pending.trigger();
  assert.equal([...pending.records.keys()].some(k => k.startsWith("users/")), false);
});
