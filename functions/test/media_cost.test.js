'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

test('repeat views validate the source but write nothing', async () => {
  const writes = [];
  let active = false;
  const ref = id => ({id, collection: () => ({doc: ref})});
  const source = {productId: 'p', shopId: 's'};
  const db = {
    collection: () => ({doc: ref}),
    runTransaction: fn => fn({
      get: async r => ({
        exists: true,
        get: k => k === 'active' ? active : k === 'shopId' ? 's' : 0,
        data: () => source,
      }),
      update: () => writes.push('update'),
      set: () => writes.push('set'),
    }),
  };
  const firestore = () => db;
  firestore.FieldValue = {serverTimestamp: () => 1};
  const handlers = {};
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, '../engagement_metrics.js'), 'utf8'), {
    exports: handlers,
    require: name => name === 'firebase-admin' ? {firestore} :
      {https: {onCall: fn => fn, HttpsError: Error}},
  });
  const view = () => handlers.updateProductEngagement(
      {productId: 'p', metric: 'viewCount'}, {auth: {uid: 'u'}});
  assert.equal((await view()).delta, 1);
  active = true;
  assert.equal((await view()).delta, 0);
  source.shopId = 'wrong';
  await assert.rejects(view(), /permission-denied/);
  assert.deepEqual(writes, ['update', 'set']);
});
