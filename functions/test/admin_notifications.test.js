/* eslint-disable require-jsdoc */
"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

// Load the real entry point while replacing external services. These tests
// never contact Firebase, payment providers, or notification recipients.
function loadApp({topicMode = false, users = [], campaigns = [], failCommit = false} = {}) {
  const writes = [];
  const commitSizes = [];
  let listedLimit;
  const snapshot = (value) => ({
    id: value.id,
    exists: true,
    data: () => value,
  });
  const db = {
    collection(name) {
      if (name === "users") {
        return {
          get: async () => ({docs: users.map(snapshot)}),
          doc(id) {
            return {
              get: async () => {
                const value = users.find((user) => user.id === id);
                return value ? snapshot(value) : {exists: false};
              },
              collection: () => ({doc: (campaignId) => ({
                path: `users/${id}/notifications/${campaignId}`,
              })}),
            };
          },
        };
      }
      assert.equal(name, "adminNotificationCampaigns");
      return {
        doc: () => ({
          id: "campaign-1",
          set: async (value) => writes.push({path: "campaign", value}),
        }),
        orderBy(field, direction) {
          assert.equal(field, "createdAt");
          assert.equal(direction, "desc");
          return {
            limit(value) {
              listedLimit = value;
              return {get: async () => ({docs: campaigns.map(snapshot)})};
            },
          };
        },
      };
    },
    batch() {
      const pending = [];
      return {
        set: (ref, value) => pending.push({path: ref.path, value}),
        async commit() {
          if (failCommit) throw new Error("Simulated write failure");
          commitSizes.push(pending.length);
          writes.push(...pending);
        },
      };
    },
  };
  const firestore = () => db;
  firestore.FieldValue = {serverTimestamp: () => "server-time"};
  class HttpsError extends Error {
    constructor(code, message) {
      super(message);
      this.code = code;
    }
  }
  const functions = {
    https: {HttpsError, onCall: (handler) => handler,
      onRequest: (handler) => handler},
    firestore:{document:()=>({onWrite:f=>f})},
    runWith: () => functions,
  };
  const exported = {};
  vm.runInNewContext(
      fs.readFileSync(path.join(__dirname, "../index.js"), "utf8"),
      {
        exports: exported,
        process: {env: {ADMIN_TOPIC_SEND: String(topicMode)}},
        console: {log() {}, error() {}},
        require(name) {
          if (name === "firebase-functions") return functions;
          if (name === "firebase-admin") {
            return {initializeApp() {}, firestore};
          }
          if (name === "crypto") return require("node:crypto");
          if (name === "razorpay") return class {};
          if (name.startsWith("./")) return {};
          throw new Error(`Unexpected dependency: ${name}`);
        },
      },
      {filename: "index.js"},
  );
  return {exported, writes, commitSizes, getLimit: () => listedLimit};
}

const adminContext = {auth: {uid: "admin-1", token: {admin: true}}};
const message = {title: "New products", message: "Find the latest products"};

test("both admin notification functions enforce authentication and admin claims",
    async () => {
      const {exported} = loadApp();
      for (const handler of [exported.sendAdminNotification,
        exported.listAdminNotificationCampaigns]) {
        await assert.rejects(handler(message, {}),
            (error) => error.code === "unauthenticated");
        await assert.rejects(handler(message,
            {auth: {uid: "customer-1", token: {}}}),
        (error) => error.code === "permission-denied");
      }
    });

test("invalid campaigns are rejected before writing", async () => {
  const app = loadApp();
  const invalid = [
    {...message, title: "ab"},
    {...message, audience: "unknown"},
    {...message, audience: "selected", userIds: []},
    {...message, audience: "selected",
      userIds: Array.from({length: 201}, (_, i) => `user-${i}`)},
  ];
  for (const data of invalid) {
    await assert.rejects(app.exported.sendAdminNotification(data, adminContext),
        (error) => error.code === "invalid-argument");
  }
  assert.equal(app.writes.length, 0);
});

test("selected recipients are deduplicated and deleted users are excluded",
    async () => {
      const app = loadApp({users: [{id: "a"}, {id: "b", isDeleted: true}]});
      const result = await app.exported.sendAdminNotification({
        ...message, audience: "selected", userIds: ["a", "a", "b", "missing"],
      }, adminContext);
      assert.equal(result.recipientCount, 1);
      const notifications = app.writes.filter((write) => write.path !== "campaign");
      assert.equal(notifications.length, 1);
      assert.equal(notifications[0].path, "users/a/notifications/campaign-1");
      assert.equal(notifications[0].value.type, "admin_announcement");
      assert.equal(notifications[0].value.isRead, false);
      assert.equal(app.writes.at(-1).value.status, "sent");
    });

test("role audiences include BOTH users and exclude other roles", async () => {
  const users = [{id: "a", role: "CUSTOMER"}, {id: "b", role: "SHOPKEEPER"},
    {id: "c", role: "BOTH"}, {id: "d", role: "CUSTOMER", is_deleted: true}];
  for (const [audience, expected] of [
    ["customer", ["a", "c"]], ["shopkeeper", ["b", "c"]],
  ]) {
    const app = loadApp({users});
    await app.exported.sendAdminNotification({...message, audience}, adminContext);
    const recipients = app.writes.filter((write) => write.path !== "campaign")
        .map((write) => write.path.split("/")[1]);
    assert.deepEqual(recipients, expected);
  }
});

test("empty audiences fail without creating a campaign", async () => {
  const app = loadApp();
  await assert.rejects(app.exported.sendAdminNotification(message, adminContext),
      (error) => error.code === "failed-precondition");
  assert.equal(app.writes.length, 0);
});

test("large campaigns split writes into bounded batches", async () => {
  const app = loadApp({
    users: Array.from({length: 401}, (_, i) => ({id: `user-${i}`})),
  });
  const result = await app.exported.sendAdminNotification(message, adminContext);
  assert.equal(result.recipientCount, 401);
  assert.deepEqual(app.commitSizes, [400, 1]);
  assert.equal(app.writes[0].value.createdBy, "admin-1");
  assert.equal(app.writes.at(-1).value.status, "sent");
});

test("failed writes mark campaigns failed and return an internal error",
    async () => {
      const app = loadApp({users: [{id: "a"}], failCommit: true});
      await assert.rejects(app.exported.sendAdminNotification(message, adminContext),
          (error) => error.code === "internal");
      assert.equal(app.writes.at(-1).value.status, "failed");
    });

test("campaign listing bounds limits and normalizes timestamps", async () => {
  const app = loadApp({campaigns: [{id: "campaign-1", title: "Hello",
    recipientCount: 2, createdAt: {toMillis: () => 1234}}]});
  const result = await app.exported.listAdminNotificationCampaigns(
      {limit: 999}, adminContext);
  assert.equal(app.getLimit(), 100);
  assert.equal(result.campaigns[0].createdAtMillis, 1234);
  assert.equal(result.campaigns[0].recipientCount, 2);
  await app.exported.listAdminNotificationCampaigns({limit: -1}, adminContext);
  assert.equal(app.getLimit(), 1);
});

test("button labels, destinations and reminder settings persist to campaign and inbox", async () => {
  const app = loadApp({users: [{id: "a"}]});
  await app.exported.sendAdminNotification({...message, route: "shop_details", shopId: "shop-a",
    buttons: [{label: "Check", action: "open_page", route: "orders"},
      {label: "Remind Me Later", action: "remind_later", delayMinutes: 60, repeatMinutes: 1440, maxOccurrences: 7}],
  }, adminContext);
  const inbox = app.writes.find(w => w.path.startsWith("users/"));
  assert.equal(inbox.value.route, "shop_details");
  assert.equal(inbox.value.shopId, "shop-a");
  assert.equal(inbox.value.buttons[0].id, "button_0");
  assert.equal(inbox.value.buttons[0].route, "orders");
  assert.equal(inbox.value.buttons[1].repeatMinutes, 1440);
  assert.equal(inbox.value.buttons.length, 2);
  assert.equal(app.writes[0].value.buttons[1].label, "Remind Me Later");
});
test("invalid routes, unsafe IDs, extra buttons and invalid reminder values fail before writes", async () => {
  const app = loadApp({users: [{id: "a"}]});
  const invalid = [
    {route: "/arbitrary"}, {route: "shop_details"}, {route: "shop_details", shopId: "a/b"},
    {buttons: "invalid"}, {buttons: [null]},
    {buttons: Array.from({length: 4}, () => ({label: "Check", action: "open_page"}))},
    {buttons: [{label: "a".repeat(25), action: "open_page"}]},
    {buttons: [{label: "Check", action: "execute_code"}]},
    {buttons: [{label: "Check", action: "open_page", route: "unknown"}]},
    {buttons: [{label: "Later", action: "remind_later", delayMinutes: -1}]},
    {buttons: [{label: "Later", action: "remind_later", repeatMinutes: 1}]},
    {buttons: [{label: "Later", action: "remind_later", maxOccurrences: 31}]},
  ];
  for (const input of invalid) await assert.rejects(app.exported.sendAdminNotification({...message, ...input}, adminContext), e => e.code === "invalid-argument");
  assert.equal(app.writes.length, 0);
});
test("legacy admin requests get actions but never an automatic cancel button", async () => {
  const app = loadApp({users: [{id: "a"}]});
  await app.exported.sendAdminNotification(message, adminContext);
  const inbox = app.writes.find(w => w.path.startsWith("users/"));
  assert.equal(inbox.value.route, "notifications");
  assert.equal(inbox.value.buttons.length, 2);
  assert.ok(inbox.value.buttons.every((button) => button.label !== "Cancel"));
});

test("admin announcements without explicit buttons get default View and Remind Later actions", async () => {
  const app = loadApp({users: [{id: "a"}]});
  await app.exported.sendAdminNotification({...message, route: "orders"}, adminContext);
  const inbox = app.writes.find((write) => write.path.startsWith("users/"));
  assert.equal(inbox.value.buttons.length, 2);
  assert.deepEqual(Array.from(inbox.value.buttons, (button) => button.label), ["View", "Remind Me Later"]);
  assert.equal(inbox.value.buttons[0].route, "orders");
  assert.equal(inbox.value.buttons[0].id, "button_0");
  assert.equal(inbox.value.buttons[1].action, "remind_later");
  assert.equal(inbox.value.buttons[1].id, "button_1");
});

test("all-user broadcasts deliver to all eligible accounts", async () => {
  const app = loadApp({users: [{id: "a"}, {id: "b"}, {id: "c", is_deleted: true}]});
  const result = await app.exported.sendAdminNotification({...message, audience: "all"}, adminContext);
  assert.equal(result.recipientCount, 2);
  assert.deepEqual(app.commitSizes, [2]);
});
test("selected recipients remain private in topic mode",async()=>{
 const app=loadApp({topicMode:true,users:[{id:'a'},{id:'b'}]});
 await app.exported.sendAdminNotification({...message,audience:'selected',userIds:['a']},adminContext);
 assert.deepEqual(app.writes.filter(w=>w.path!=='campaign').map(w=>w.path),['users/a/notifications/campaign-1']);
});
