'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

function load(product) {
  const source = fs.readFileSync(path.join(__dirname, '..', 'product_share_landing.js'), 'utf8');
  const exports = {};
  const context = {
    exports,
    require: (name) => {
      if (name === './app_branding.json') return {
        name: 'Monomart', appBaseUrl: 'https://share.example',
        webBaseUrl: 'https://monomart.web.app',
        playStoreUrl: 'https://play.google.com/store/apps/details?id=com.codenest.shopfinder',
      };
      if (name === 'firebase-functions') return {https: {onRequest: fn => fn}};
      if (name === 'firebase-admin') return {firestore: () => ({collection: () => ({
        doc: () => ({get: async () => ({exists: product != null, data: () => product})}),
      })})};
      throw new Error(`Unexpected dependency: ${name}`);
    },
    URL, console,
  };
  vm.runInNewContext(source, context, {filename: 'product_share_landing.js'});
  return exports;
}

async function requestPage(handler, route, method='GET') {
  const output = {code: 200, body: '', headers: {}};
  const res = {
    status(code) {output.code = code; return this;},
    set(key, value) {if (typeof key === 'string') output.headers[key] = value;
      else Object.assign(output.headers, key); return this;},
    send(body) {output.body = body; return this;},
  };
  await handler({method, path: route}, res);
  return output;
}

function executePreviewScript(html, userAgent) {
  const script = html.match(/<script>([\s\S]*?)<\/script>/);
  assert.ok(script, 'interactive page script is present');
  const button = {href: '', textContent: ''};
  const secondaryLinks = [{style: {}}, {style: {}}];
  let navigationCount = 0;
  vm.runInNewContext(script[1], {
    navigator: {userAgent},
    window: {location: {replace: () => navigationCount++, assign: () => navigationCount++}},
    document: {
      getElementById: (name) => name === 'view-product' ? button : null,
      querySelectorAll: (name) => name === '.android-only' ? secondaryLinks : [],
    },
  });
  return {button, secondaryLinks, navigationCount};
}

test('public preview path preserves image, price, title and social preview metadata', async () => {
  const functions = load({
    productName: 'Coffee & Tea <script>alert(1)</script>',
    generalAttributes: {sellingPrice: 499},
    mainImage: 'https://cdn.example/image.jpg',
  });
  const response = await requestPage(functions.productShareLanding, '/p/PROD_123');
  assert.equal(response.code, 200);
  assert.match(response.body, /https:\/\/share\.example\/p\/PROD_123/);
  assert.match(response.body, /og:image.*https:\/\/cdn\.example\/image\.jpg/);
  assert.match(response.body, /₹499/);
  assert.match(response.body, /<figure><img/);
  assert.match(response.body, /View product in Monomart/);
  assert.match(response.body, /shopfinder:\/\/product\/PROD_123/);
  assert.match(response.body, /https:\/\/monomart\.web\.app\/product\/PROD_123/);
  assert.match(response.body, /product_id%3DPROD_123/);
  assert.match(response.body, /Coffee &amp; Tea &lt;script&gt;/);
  assert.doesNotMatch(response.body, /<script>alert/);
});

test('existing /product/<id> public links still serve the product preview', async () => {
  const functions = load({productName: 'Old link product'});
  const response = await requestPage(functions.productShareLanding, '/product/OLDSKU');
  assert.equal(response.code, 200);
  assert.match(response.body, /Old link product/);
  assert.match(response.body, /id="view-product"/);
});

test('landing page does NOT redirect on load on any platform, it only changes the button destination', async () => {
  const functions = load({productName: 'Sample'});
  const response = await requestPage(functions.productShareLanding, '/p/SKU-987');
  for (const userAgent of [
    'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0)',
    'Mozilla/5.0 (Macintosh; Intel Mac OS X)',
    'Mozilla/5.0 (Linux; Android 15)',
    'Mozilla/5.0 (X11; Linux x86_64)',
  ]) {
    const {button, secondaryLinks, navigationCount} = executePreviewScript(response.body, userAgent);
    assert.equal(navigationCount, 0, 'preview stays visible until user clicks');
    if (userAgent.includes('Android')) {
      assert.match(button.href, /^intent:\/\/product\/SKU-987#Intent;scheme=shopfinder;/);
      assert.match(button.href, /package=com\.codenest\.shopfinder;/);
      assert.match(button.href, /S\.browser_fallback_url=https%3A%2F%2Fplay\.google\.com/);
      assert.match(button.href, /product_id%253DSKU-987/);
      assert.equal(button.textContent, 'View Product in Android App');
      assert.equal(secondaryLinks[0].style.display, 'block');
    } else {
      assert.equal(button.href, 'https://monomart.web.app/product/SKU-987');
      assert.equal(button.textContent, 'View Product on Monomart Web');
      assert.equal(secondaryLinks[0].style.display, undefined);
    }
  }
});

test('invalid IDs and deleted products never expose sensitive product details', async () => {
  const functions = load({productName: 'Hidden product', is_deleted: true});
  assert.equal((await requestPage(functions.productShareLanding, '/p/..')).code, 404);
  assert.equal((await requestPage(functions.productShareLanding, '/product/..')).code, 404);
  const hidden = await requestPage(functions.productShareLanding, '/p/PROD999');
  assert.equal(hidden.code, 404);
  assert.match(hidden.body, /no longer available/);
  assert.doesNotMatch(hidden.body, /Hidden product/);
});

test('unsafe image URL is not echoed into Open Graph metadata', async () => {
  const functions = load({productName:'Safe item', mainImage:'javascript:alert(1)'});
  const result = await requestPage(functions.productShareLanding, '/p/ITEM42');
  assert.equal(result.code, 200);
  assert.doesNotMatch(result.body, /javascript:/);
  assert.doesNotMatch(result.body, /og:image/);
});

test('missing product has a usable web destination and hides unavailable details', async () => {
  const functions = load(null);
  const response = await requestPage(functions.productShareLanding, '/p/ITEM_5');
  assert.equal(response.code, 404);
  assert.match(response.body, /https:\/\/monomart\.web\.app\/product\/ITEM_5/);
  assert.match(response.body, /no longer available/);
});

test('sharing and Flutter web hosting routes preserve preview-first contract', () => {
  const root = path.join(__dirname, '..', '..');
  const hosting = JSON.parse(fs.readFileSync(path.join(root, 'firebase.json'), 'utf8'));
  const share = hosting.hosting.find(h => h.target === 'sharing');
  assert.ok(share.rewrites.some(r => r.source === '/p/**' && r.function === 'productShareLanding'));
  assert.ok(share.rewrites.some(r => r.source === '/product/**' && r.function === 'productShareLanding'));
  const app = hosting.hosting.find(h => h.target === 'app');
  assert.ok(app.rewrites.some(r => r.source === '**' && r.destination === '/index.html'));
  const dart = fs.readFileSync(path.join(root, 'lib/app/data/services/product_sharing_service.dart'), 'utf8');
  assert.match(dart, /Uri\.https\(domain, '\/p\/\$productId'\)/);
});
