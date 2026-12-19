'use strict';
const assert = require('node:assert/strict');
const test = require('node:test');
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');

function load(file, db, env = {}) {
  const exports = {};
  const firestore = () => db;
  firestore.FieldValue = {serverTimestamp: () => 123, increment: n => n};
  firestore.FieldPath = {documentId: () => '__name__'};
  class HttpsError extends Error {
    constructor(code, message) { super(message); this.code = code; }
  }
  const functions = {https: {onCall: f => f, HttpsError},
    runWith: () => functions, pubsub: {schedule: () => ({onRun: f => f})},
    firestore: {document: () => ({onUpdate: f => f})}};
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, '..', file + '.js'), 'utf8'), {
    exports, process: {env}, require(name) {
      if (name === 'firebase-admin') return {firestore, storage: () => ({bucket: () => ({})})};
      if (name === 'firebase-functions') return functions;
      return name.startsWith('.') ? require('../' + name) : require(name);
    },
  });
  return exports;
}
const ctx = {auth: {uid: 'owner'}};
const payload = {shopId: 's', title: 'Offer', message: 'New stock'};

function campaign(count, env) {
  const recipients = [];
  const pages = [];
  let reserved = 0;
  let offset = 0;
  const followers = {
    where() { return this; }, orderBy() { return this; }, select() { return this; },
    startAfter(doc) { offset = Number(doc.id) + 1; return this; },
    limit(n) {
      return {get: async () => {
        const size = Math.min(n, count - offset);
        return {size, docs: Array.from({length: size}, (_, i) => ({id: String(i + offset)}))};
      }};
    },
  };
  const ref = {id: 'campaign', set: async () => {}};
  const shop = {collection: name => name === 'followers' ? followers : {doc: () => ref}};
  const db = {
    collection: name => ({doc: id => name === 'shops' ? shop :
      {collection: kind => { assert.equal(kind, 'notifications'); return {doc: () => id}; }}}),
    runTransaction: fn => fn({
      get: async q => q === shop ? {exists: true, data: () => ({
        ownerId: 'owner', packageStatus: 'active', categoryLimits: {notifications: 1},
      })} : q.get(),
      update: () => reserved++, set: () => {},
    }),
    batch() {
      let size = 0;
      return {set(id) { recipients.push(id); size++; }, commit: async () => pages.push(size)};
    },
  };
  const app = load('shop_follower_notifications', db, env);
  return {run: () => app.sendShopFollowerNotification(payload, ctx),
    recipients, pages, reserved: () => reserved};
}
test('805 followers receive unique inbox entries with no second push sender', async () => {
  const app = campaign(805, {});
  await app.run();
  assert.deepEqual(app.pages, [400, 400, 5]);
  assert.equal(new Set(app.recipients).size, 805);
  assert.equal(app.reserved(), 1);
});
test('an exact page boundary delivers all followers once', async () => {
  const app = campaign(800, {});
  await app.run();
  assert.deepEqual(app.pages, [400, 400]);
  assert.equal(new Set(app.recipients).size, 800);
});
test('video creation remains available and requires an authenticated owner', async () => {
  const db = {collection: () => ({doc: () => ({})}),
    runTransaction: fn => fn({get: async () => ({exists: true, data: () => ({ownerId: 'owner'})})})};
  const app = load('product_videos', db);
  await assert.rejects(app.beginProductVideo({shopId: 's', productId: 'p'}, {}),
      e => e.code === 'unauthenticated');
});
test('referral network groups 23 branches into three lookups', async () => {
  const sizes = [];
  const db = {collection: () => ({where: (_, op, ids) => ({
    orderBy() {return this;}, select() {return this;},
    async get() {
      if (op === '==') return {docs: Array.from({length: 23}, (_, i) =>
        ({id: String(i), data: () => ({})}))};
      sizes.push(ids.length);
      return {docs: ids.map(id => ({id: 'child-' + id, data: () => ({referredByUserId: id})}))};
    },
  })})};
  const result = await load('account_profile', db).getReferralNetwork({}, ctx);
  assert.deepEqual(sizes, [10, 10, 3]);
  for (const parent of result.level1) assert.equal(parent.level2[0].uid, 'child-' + parent.uid);
});
test('quota stops at five listed products and ignores both deletion fields', async () => {
  const input = {product: {shopId: 's', productId: 'p', productName: 'Test',
    generalAttributes: {}, categorySpecificAttributes: {}, mainImage: 'photo'}};
  async function attempt(rows, reads) {
    const shop = {exists: true, get: () => 'owner', data: () => ({})};
    const query = {
      where() {return this;}, orderBy() {return this;}, select() {return this;},
      startAfter(doc) {this.offset = doc.id + 1; return this;},
      limit(n) {
        const start = this.offset || 0;
        const docs = rows.slice(start, start + n).map((data, i) => ({id: start + i, data: () => data}));
        reads.push(docs.length);
        return {size: docs.length, docs};
      },
      doc: () => ({exists: false}),
    };
    const db = {
      collection: name => name === 'shops' ? {doc: () => shop} : query,
      runTransaction: fn => fn({get: async ref => ref, create() {}, update() {}}),
    };
    return load('shop_product_quota', db).createShopProduct(input, ctx);
  }
  const reads = [];
  await assert.rejects(attempt(Array(500).fill({}), reads), e => e.code === 'resource-exhausted');
  assert.deepEqual(reads, [5]);
  const saved = await attempt([{is_deleted: true}, {}, {}, {isDeleted: true}, {}, {}], []);
  assert.equal(saved.used, 5);
});
test('warm product quota avoids listing query and maintains revision',async()=>{
 const shop={exists:true,get:()=> 'owner',data:()=>({productUsage:2,productQuotaRevision:7,productUsageRevision:7})};
 const query={doc:()=>({exists:false}),where(){return this;},orderBy(){return this;},select(){return this;},limit(){throw Error('unexpected scan');}};
 const writes=[];
 const db={collection:n=>n==='shops'?{doc:()=>shop}:query,
   runTransaction:f=>f({get:async r=>r,create(){},update:(_,v)=>writes.push(v)})};
 const api=load('shop_product_quota',db);
 const result=await api.createShopProduct({product:{shopId:'s',productId:'p',productName:'Item',mainImage:'photo',categorySpecificAttributes:{},generalAttributes:{}}},ctx);
 assert.equal(result.used,3);
 assert.equal(writes[0].productUsageRevision,8);
});
