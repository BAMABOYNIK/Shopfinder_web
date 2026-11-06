'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const vm = require('node:vm');

let fakeRecord = {exists: true, data: () => ({
  productName: 'Sample Product', mainImage: 'https://cdn.example.com/photo.jpg',
  generalAttributes: {sellingPrice: 199},
})};
const mockDb = {collection: () => ({doc: () => ({get: async () => fakeRecord})})};
const mockModule = {exports: {}};
vm.runInNewContext(readFileSync(resolve(__dirname, '../product_share_landing.js'), 'utf8'), {
  module: mockModule, exports: mockModule.exports, console, URL,
  require: (name) => {
    if (name === 'firebase-functions') return {https: {onRequest: (f) => f}};
    if (name === 'firebase-admin') return {firestore: () => mockDb};
    if (name === './app_branding.json') return {name: 'Monomart', appBaseUrl: 'https://monomart-share.web.app', webBaseUrl: 'https://monomart.web.app', playStoreUrl: 'https://play.google.com/store/apps/details?id=com.codenest.shopfinder'};
    throw Error('Unexpected dependency');
  },
});
const {productShareLanding, _buildLanding, _validId} = mockModule.exports;
function response() {
  return {
    code: 200, headers: {}, body: '',
    set(a, b) {if (typeof a === 'object') Object.assign(this.headers, a); else this.headers[a] = b; return this;},
    status(c) {this.code = c; return this;},
    send(b) {this.body = b; return this;},
  };
}

test('valid product, web and mobile CTAs, and metadata', async () => {
  fakeRecord = {exists: true, data: () => ({productName: 'Nice shoes', mainImage: 'https://cdn.example.com/test.jpg', generalAttributes: {sellingPrice: 350}})};
  const res = response();
  await productShareLanding({method:'GET', path:'/p/SKU_12'}, res);
  assert.equal(res.code, 200);
  assert.match(res.body, /property="og:image"/);
  assert.match(res.body, /https:\/\/monomart.web.app\/\?shared_product=SKU_12/);
  assert.match(res.body, /https:\/\/monomart-share.web.app\/p\/SKU_12/);
  assert.match(res.body, /id=\"view-product\"/);
  assert.match(res.body, /intent:\/\/product\/SKU_12/);
  assert.doesNotMatch(res.body, /window\.location\.replace/);
  assert.match(res.body, /shopfinder:\/\/product\/SKU_12/);
  assert.match(res.body, /product_id%3DSKU_12/);
  assert.match(res.body, /₹350/);
  assert.match(res.body, /Monomart/);
});

test('escapes hostile product names and refuses javascript image URLs', () => {
  const html = _buildLanding({id:'OK', name:'<script>bad</script>', image:'javascript:alert(1)', price:''});
  assert.doesNotMatch(html, /<script>bad<\/script>/);
  assert.doesNotMatch(html, /og:image/);
  assert.match(html, /&lt;script&gt;/);
});

test('deleted products return unavailable and browse link', async () => {
  fakeRecord = {exists: true, data: () => ({is_deleted: true})};
  const res = response();
  await productShareLanding({method:'GET', path:'/product/GONE'}, res);
  assert.equal(res.code, 404);
  assert.match(res.body, /no longer available/);
  assert.doesNotMatch(res.body, /\?shared_product=GONE/);
});

test('rejects malformed IDs and methods', async () => {
  assert.equal(_validId('../evil'), false);
  for (const path of ['/product/%2Fadmin', '/product/a/b', '/product/%3Cscript%3E']) {
    const res = response();
    await productShareLanding({method:'GET', path}, res);
    assert.equal(res.code, 404);
  }
  const res = response();
  await productShareLanding({method:'POST', path:'/product/GOOD'}, res);
  assert.equal(res.code, 405);
});

test('legacy preview URLs still work, without redirecting at page load', async () => {
  fakeRecord = {exists: true, data: () => ({productName:'Old link', mainImage:'', generalAttributes:{sellingPrice:40}})};
  const res = response();
  await productShareLanding({method:'GET', path:'/product/OLD_12'}, res);
  assert.equal(res.code, 200);
  assert.match(res.body, /View Product/);
  assert.doesNotMatch(res.body, /window\.location\.replace/);
});

test('preview only changes product destination on Android after user clicks', () => {
  const html = _buildLanding({id:'SKU_12', name:'Nice product', image:'', price:'₹200'});
  const script = html.match(/<script>([\s\S]*?)<\/script>/)[1];
  for (const [ua, android] of [['Mozilla/5.0 (iPhone) Safari', false], ['Mozilla/5.0 Android Chrome', true]]) {
    const button = {href: 'https://monomart.web.app/?shared_product=SKU_12', textContent: 'View Product'};
    const additionalButtons = [{style: {display: 'none'}}, {style: {display: 'none'}}];
    const hint = {textContent:'Tap View Product to continue.'};
    vm.runInNewContext(script, {
      navigator: {userAgent: ua},
      document: {
        getElementById: (id) => id === 'view-product' ? button : hint,
        querySelectorAll: () => additionalButtons,
      },
    });
    if (android) {
      assert.match(button.href, /^intent:\/\/product\/SKU_12/);
      assert.match(button.href, /browser_fallback_url=.*play\.google\.com/);
      assert.match(button.textContent, /Android App/);
      assert.deepEqual(additionalButtons.map((b) => b.style.display), ['block','block']);
    } else {
      assert.equal(button.href, 'https://monomart.web.app/?shared_product=SKU_12');
      assert.equal(button.textContent, 'View Product');
      assert.deepEqual(additionalButtons.map((b) => b.style.display), ['none','none']);
    }
  }
});
