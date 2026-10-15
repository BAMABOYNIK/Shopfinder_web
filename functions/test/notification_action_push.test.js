"use strict";
const assert = require('node:assert/strict');
const test = require('node:test');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
test('real push trigger passes buttons and recipient data, chunks tokens, and configures APNs actions', async () => {
  let handler; const sent = []; const updates = [];
  const source = fs.readFileSync(path.join(__dirname, '../wallet_withdraw_union_bulk_patch.js'), 'utf8');
  const trigger = source.slice(source.indexOf('exports.sendPushForUserNotification ='));
  const tokenDocs = Array.from({length: 501}, (_, i) => ({data: () => ({token: `token-${i}`}), ref: {id: i}}));
  const db = {collection: () => ({doc: () => ({collection: () => ({get: async () => ({docs: tokenDocs})})})})};
  vm.runInNewContext(trigger, {
    exports: {}, db, COLLECTIONS: {users: 'users'}, now: () => 'now', console,
    functions: {firestore: {document: () => ({onCreate: fn => { handler = fn; }})}},
    admin: {messaging: () => ({async sendEachForMulticast(payload) {
      sent.push(payload); return {responses: payload.tokens.map(() => ({success: true})), successCount: payload.tokens.length, failureCount: 0};
    }})},
  });
  await handler({data: () => ({title: 'Check', route: 'orders', buttons: [{id: 'button_0', label: 'View', action: 'open_page', route: 'orders'}]}),
    ref: {set: async value => updates.push(value)}}, {params: {userUid: 'u1', notificationId: 'n1'}});
  assert.equal(sent.length, 2); assert.equal(sent[0].tokens.length, 500);
  assert.equal(sent[1].tokens.length, 1); assert.equal(sent[0].notification, undefined);
  assert.equal(sent[0].data.userUid, 'u1'); assert.equal(sent[0].data.route, 'orders');
  assert.equal(JSON.parse(sent[0].data.buttons)[0].label, 'View');
  assert.equal(sent[0].apns.payload.aps['mutable-content'], 1);
  assert.equal(sent[0].apns.payload.aps.alert.title, 'Check');
  assert.equal(updates[0].pushSuccessCount, 501);
});
