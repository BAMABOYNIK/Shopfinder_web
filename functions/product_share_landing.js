'use strict';

const functions = require('firebase-functions');
const admin = require('firebase-admin');
const {name: appName, appBaseUrl: CANONICAL_HOST, webBaseUrl: WEB_APP_HOST, playStoreUrl: PLAY_STORE_URL} = require('./app_branding.json');

// The preview (sharing) and Flutter Web (app) have distinct Hosting sites.
// /p/ must not be registered as an Android verified App Link.
const VALID_ID = /^[A-Za-z0-9_-]{1,128}$/;

function escapeHtml(value) {
  return String(value == null ? '' : value).replace(/[&<>"']/g, (c) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[c]);
}

function safeImage(value) {
  if (typeof value !== 'string') return '';
  try {
    const url = new URL(value);
    return url.protocol === 'https:' ? url.toString() : '';
  } catch (_) {
    return '';
  }
}

function money(value) {
  const amount = Number(value);
  return Number.isFinite(amount) && amount >= 0
    ? `₹${amount.toLocaleString('en-IN', {maximumFractionDigits: 2})}` : '';
}

function buildLanding({id, name, image, price, unavailable = false}) {
  const encodedId = encodeURIComponent(id);
  const canonical = `${CANONICAL_HOST}/p/${encodedId}`;
  const webLink = `${WEB_APP_HOST}/?shared_product=${encodedId}`;
  const nativeAppLink = `shopfinder://product/${encodedId}`;
  const playUrl = new URL(PLAY_STORE_URL);
  playUrl.searchParams.set('referrer', `product_id=${id}`);
  const playLink = playUrl.toString();
  const androidPackage = playUrl.searchParams.get('id');
  // Chrome Android intents open an installed app, or use Google Play as fallback.
  const androidIntent = `intent://product/${encodedId}` +
    `#Intent;scheme=shopfinder;package=${androidPackage};` +
    `S.browser_fallback_url=${encodeURIComponent(playLink)};end`;
  const label = unavailable ? 'Product unavailable' : name;
  const title = `${label} — ${appName}`;
  const desc = unavailable
    ? `This product is no longer available. Discover more products on ${appName}.`
    : `${name}${price ? ` · ${price}` : ''}. See product details on ${appName}.`;
  const img = safeImage(image);
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(title)}</title><meta name="description" content="${escapeHtml(desc)}">
<link rel="canonical" href="${escapeHtml(canonical)}">
<meta property="og:type" content="product"><meta property="og:site_name" content="${escapeHtml(appName)}">
<meta property="og:title" content="${escapeHtml(title)}"><meta property="og:description" content="${escapeHtml(desc)}">
<meta property="og:url" content="${escapeHtml(canonical)}">
${img && !unavailable ? `<meta property="og:image" content="${escapeHtml(img)}"><meta name="twitter:card" content="summary_large_image">` : '<meta name="twitter:card" content="summary">'}
<meta name="theme-color" content="#1463de">
<style>
:root{font-family:system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;color:#17223c;background:#f3f6fc}
*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;padding:22px}
.card{width:min(100%,520px);background:white;border:1px solid #dfe6f2;border-radius:22px;overflow:hidden;box-shadow:0 10px 35px #17335b12}
.brand{padding:17px 22px;border-bottom:1px solid #ebeff6;font-weight:800;color:#1858a4}
figure{margin:0;aspect-ratio:16/11;display:grid;place-items:center;background:#f7f9ff}
figure img{width:100%;height:100%;object-fit:contain}main{padding:24px}h1{font-size:25px;line-height:1.25;margin:0 0 12px;overflow-wrap:anywhere}
.price{font-size:22px;font-weight:700;color:#1d5ca8;margin:0 0 20px}.sub{color:#56647f;line-height:1.6;margin:0 0 20px}
a.button{display:block;text-align:center;text-decoration:none;padding:15px 12px;border-radius:11px;font-weight:700;margin:11px 0}
.primary{background:#1463de;color:white}.secondary{background:#eaf1ff;color:#1559b6}
.android-only{display:none}
small{color:#66748d;line-height:1.6;display:block;margin-top:18px}
</style></head><body><div class="card"><div class="brand">${escapeHtml(appName)}</div>
${img && !unavailable ? `<figure><img src="${escapeHtml(img)}" alt="${escapeHtml(name)}"></figure>` : ''}
<main><h1>${escapeHtml(unavailable ? 'This product is no longer available' : name)}</h1>
${price && !unavailable ? `<p class="price">${escapeHtml(price)}</p>` : ''}
<p class="sub">${escapeHtml(desc)}</p>
${!unavailable ? `<a id="view-product" class="button primary" href="${escapeHtml(webLink)}">View Product</a>` : `<a class="button primary" href="${escapeHtml(WEB_APP_HOST)}">Browse other products</a>`}
${!unavailable ? `<a class="button secondary android-only" href="${escapeHtml(nativeAppLink)}">Open Android app</a>
<a class="button secondary android-only" href="${escapeHtml(playLink)}">Get app on Google Play</a>
<small id="platform-hint">Tap View Product to continue.</small>
<script>
(function () {
  var isAndroid = /Android/i.test(navigator.userAgent || '');
  if (!isAndroid) return;
  var cta = document.getElementById('view-product');
  if (cta) {
    cta.href = ${JSON.stringify(androidIntent)};
    cta.textContent = 'View Product in Android App';
  }
  document.querySelectorAll('.android-only').forEach(function (a) {
    a.style.display = 'block';
  });
  var hint = document.getElementById('platform-hint');
  if (hint) hint.textContent = 'If your browser cannot open the app, use the buttons above.';
})();
</script>` : ''}
</main></div></body></html>`;
}

exports.productShareLanding = functions.https.onRequest(async (req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.set('Allow', 'GET, HEAD').status(405).send('Method not allowed');
    return;
  }
  const match = /^\/(?:p|product)\/([^/]+)\/?$/.exec(req.path || '');
  let id;
  try {
    id = match ? decodeURIComponent(match[1]) : null;
  } catch (_) {
    id = null;
  }
  if (!id || !VALID_ID.test(id)) {
    res.status(404).send('Product link not found');
    return;
  }
  let product;
  try {
    const doc = await admin.firestore().collection('products').doc(id).get();
    if (doc.exists && doc.data()?.is_deleted !== true) product = doc.data();
  } catch (e) {
    console.error('Failed to load product-share preview', e);
    res.status(503).send('Temporarily unable to load this product');
    return;
  }
  const unavailable = !product;
  const name = String(product?.productName || `${appName} product`).trim().slice(0, 140);
  const price = product?.generalAttributes ? money(product.generalAttributes.sellingPrice) : '';
  res.set({
    'Content-Type': 'text/html; charset=utf-8',
    'Cache-Control': 'public, max-age=60, s-maxage=120',
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'strict-origin-when-cross-origin',
    'X-Frame-Options': 'DENY',
  });
  res.status(unavailable ? 404 : 200).send(buildLanding({
    id, name, image: product?.mainImage, price, unavailable,
  }));
});

exports._buildLanding = buildLanding;
exports._escapeHtml = escapeHtml;
exports._validId = (id) => VALID_ID.test(id);
