'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const brand = require('../app_branding.json');
const source = fs.readFileSync(path.join(__dirname, '../referral_shop_landing.js'), 'utf8');

async function visit(route, {active = true, agent = 'Android'} = {}) {
  const rows = {
    users: [{id: 'owner', referralCode: 'SHOP1234'}],
    shops: [{id: 'mine', ownerId: 'owner', shopName: 'Toy shop', activePackageId: 'p',
      packageStatus: active ? 'active' : 'expired', packageExpiryDate: {toMillis: () => Date.now() + 60000}}],
    products: [{id: 'toy', productName: 'Red car', shopId: 'mine'},
      {id: 'hidden', shopId: 'mine', is_deleted: true}, {id: 'other', shopId: 'another'}],
  };
  const db = {collection: key => ({
    where(field, op, value) {
      assert.equal(op, '==');
      const docs = rows[key].filter(row => row[field] === value)
        .map(row => ({id: row.id, data: () => row}));
      return {limit() {return this;}, get: async () => ({docs, empty: !docs.length})};
    },
  })};
  const exports = {};
  const dependencies = {'firebase-functions': {https: {onRequest: fn => fn}},
    'firebase-admin': {firestore: () => db}, './app_branding.json': brand,
    './product_share_landing': {_escapeHtml: s => String(s).replaceAll('&', '&amp;')}};
  vm.runInNewContext(source, {exports, URL, console, require: name => dependencies[name]});
  const url = new URL(route, brand.appBaseUrl);
  const res = {set() {return this;}, type() {return this;}, send(body) {this.body = body;},
    status(code) {this.code = code; return this;}, redirect(code, to) {this.code = code; this.to = to;}};
  await exports.referralShopLanding({method: 'GET', path: url.pathname,
    query: Object.fromEntries(url.searchParams), get: () => agent}, res);
  return res;
}

test('shop QR offers Android app with the original referral on both install and open', async () => {
  const {body} = await visit('/register?ref=shop1234');
  assert.match(body, /intent:\/\/[^"]+\/register\?ref_code=SHOP1234#Intent/);
  assert.match(decodeURIComponent(decodeURIComponent(body)), /referrer=ref_code=SHOP1234/);
  assert.match(body, /href="\/browse-shop\/SHOP1234"/);
});

test('declining immediately or returning from the app attempt opens the offer', async () => {
  const {body} = await visit('/register?ref=SHOP1234');
  const script = body.match(/<script>([\s\S]*?)<\/script>/)[1];
  const events = {};
  const offer = {open: false, showModal() {this.open = true;},
    close() {this.open = false; events.close();}, addEventListener: (e, fn) => events[e] = fn};
  const elements = {app: {}, close: {}, later: {}, offer};
  const document = {visibilityState: 'visible', getElementById: id => elements[id],
    addEventListener: (e, fn) => events[e] = fn};
  const history = {replaceState(state) {this.state = state;}};
  vm.runInNewContext(script, {document, history, location: new URL('https://example.org/register?ref=SHOP1234'),
    window: {addEventListener: (e, fn) => events[e] = fn}, setTimeout: () => 1, clearTimeout() {}});
  events.pageshow();
  assert.equal(offer.open, false);
  elements.later.onclick();
  assert.equal(offer.open, true);
  elements.close.onclick();
  elements.app.onclick();
  document.visibilityState = 'hidden';
  events.visibilitychange();
  assert.equal(offer.open, false);
  document.visibilityState = 'visible';
  events.pageshow();
  assert.equal(offer.open, true);
});

test('browser shop is public, scoped to the owner and hides deleted products', async () => {
  const {body} = await visit('/browse-shop/SHOP1234');
  assert.match(body, /Toy shop/);
  assert.match(body, /href="\/p\/toy"/);
  assert.doesNotMatch(body, /\/p\/(other|hidden)/);
  assert.equal((await visit('/browse-shop/SHOP1234', {active: false})).code, 404);
  assert.equal((await visit('/browse-shop/UNKNOWN1')).code, 404);
});

test('ordinary referrals keep registration and install destinations', async () => {
  const result = await visit('/register?ref=UNKNOWN1');
  assert.equal(new URL(result.to).searchParams.get('referrer'), 'ref_code=UNKNOWN1');
  assert.equal((await visit('/register?ref=UNKNOWN1', {agent: 'iPhone'})).to,
    brand.webBaseUrl + '/register?ref_code=UNKNOWN1');
});

for (const agent of ['iPhone', 'iPad', 'Other mobile browser']) {
  test(agent + ' can continue with the referral or browse the same shop as a guest', async () => {
    const {body} = await visit('/register?ref=shop1234', {agent});
    assert.ok(body.includes('href="' + brand.webBaseUrl + '/register?ref_code=SHOP1234"'));
    assert.match(body, /href="\/browse-shop\/SHOP1234"/);
    assert.doesNotMatch(body, /intent:\/\/|play\.google\.com/);
  });
}
