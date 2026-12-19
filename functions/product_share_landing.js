'use strict';

const functions = require('firebase-functions');
const admin = require('firebase-admin');

const {
  name: APP_NAME, appBaseUrl: HOST, webBaseUrl: WEB_APP_URL,
  playStoreUrl: PLAY_STORE_URL,
} = require('./app_branding.json');
const VALID_ID = /^[A-Za-z0-9_-]{1,128}$/;

function escapeHtml(value) {
  return String(value == null ? '' : value).replace(/[&<>"']/g, (c) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[c]);
}

function safeImageUrl(value) {
  if (typeof value !== 'string') return '';
  try {
    const url = new URL(value);
    return url.protocol === 'https:' ? url.toString() : '';
  } catch (_) {
    return '';
  }
}

function money(value) {
  const price = Number(value);
  return Number.isFinite(price) && price >= 0
    ? `₹${price.toLocaleString('en-IN', {maximumFractionDigits: 2})}` : '';
}

function page({id, name, image, price, unavailable = false}) {
  // /p/ is the public *preview* path; Android App Links must not intercept it.
  const canonical = `${HOST}/p/${encodeURIComponent(id)}`;
  const link = `shopfinder://product/${encodeURIComponent(id)}`;
  const webProduct = `${WEB_APP_URL}/product/${encodeURIComponent(id)}`;
  const playUrl = new URL(PLAY_STORE_URL);
  playUrl.searchParams.set('referrer', `product_id=${id}`);
  const play = playUrl.toString();
  const androidPackage = playUrl.searchParams.get('id') || 'com.codenest.shopfinder';
  // Chrome's intent URL opens an installed Android app using the existing
  // shopfinder://product/<id> intent filter, or falls back to Google Play.
  const androidIntent = `intent://product/${encodeURIComponent(id)}` +
    `#Intent;scheme=shopfinder;package=${androidPackage};` +
    `S.browser_fallback_url=${encodeURIComponent(play)};end`;

  const title = unavailable ? `Product unavailable — ${APP_NAME}` : `${name} — ${APP_NAME}`;
  const description = unavailable ? `Discover other products from nearby shops on ${APP_NAME}.` :
    `${name}${price ? ' · ' + price : ''}. See the details on ${APP_NAME}.`;
  const previewImage = safeImageUrl(image);
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${escapeHtml(title)}</title><meta name="description" content="${escapeHtml(description)}">
<link rel="canonical" href="${escapeHtml(canonical)}">
<meta property="og:type" content="product"><meta property="og:site_name" content="${escapeHtml(APP_NAME)}">
<meta property="og:title" content="${escapeHtml(title)}"><meta property="og:description" content="${escapeHtml(description)}">
<meta property="og:url" content="${escapeHtml(canonical)}">
${previewImage ? `<meta property="og:image" content="${escapeHtml(previewImage)}"><meta name="twitter:card" content="summary_large_image">` : '<meta name="twitter:card" content="summary">'}
<meta name="theme-color" content="#1463de">

<style>
:root{font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;color:#17223c;background:#f3f6fc}
*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;padding:22px}
.card{width:min(100%,500px);background:white;border:1px solid #dfe6f2;border-radius:22px;overflow:hidden;box-shadow:0 10px 35px #17335b12}
.brand{padding:17px 22px;border-bottom:1px solid #ebeff6;font-weight:800;color:#1858a4}
figure{margin:0;aspect-ratio:16/11;display:grid;place-items:center;background:#f7f9ff}
figure img{width:100%;height:100%;object-fit:contain}main{padding:24px}h1{font-size:26px;line-height:1.2;margin:0 0 12px;overflow-wrap:anywhere}
.price{font-size:22px;font-weight:700;color:#1d5ca8;margin:0 0 20px}.sub{color:#56647f;line-height:1.6;margin:0 0 20px}
a.button{display:block;text-align:center;text-decoration:none;padding:15px 12px;border-radius:11px;font-weight:700;margin:11px 0}
.primary{background:#1463de;color:white}.secondary{background:#eaf1ff;color:#1559b6}
small{color:#66748d;line-height:1.6;display:block;margin-top:18px}
.android-only{display:none}
</style></head><body><div class="card"><div class="brand">${escapeHtml(APP_NAME)}</div>
${previewImage && !unavailable ? `<figure><img src="${escapeHtml(previewImage)}" alt="${escapeHtml(name)}"></figure>` : ''}
<main><h1>${escapeHtml(unavailable ? 'This product is no longer available' : name)}</h1>
${price && !unavailable ? `<p class="price">${escapeHtml(price)}</p>` : ''}
<p class="sub">${escapeHtml(description)}</p>
<a id="view-product" class="button primary" href="${escapeHtml(webProduct)}">View product in ${escapeHtml(APP_NAME)}</a>
<a id="open-android-app" class="button secondary android-only" href="${escapeHtml(link)}">Open Android app (alternate)</a>
<a class="button secondary android-only" href="${escapeHtml(play)}">Get Android app on Google Play</a>
<small>Preview the product here first. Tap the button above to continue. On Android it opens the app or offers Google Play; on iPhone and other devices it opens the full ${escapeHtml(APP_NAME)} website.</small>
</main></div>
<script>
// Keep the product preview visible on EVERY device. Do not navigate on page load.
// Select the destination only when the visitor taps the primary button.
(function () {
  var isAndroid = /Android/i.test(navigator.userAgent || '');
  var button = document.getElementById('view-product');
  if (isAndroid) {
    button.href = ${JSON.stringify(androidIntent)};
    button.textContent = 'View Product in Android App';
    document.querySelectorAll('.android-only').forEach(function (el) {
      el.style.display = 'block';
    });
  } else {
    button.href = ${JSON.stringify(webProduct)};
    button.textContent = 'View Product on Monomart Web';
  }
}());
</script>
</body></html>`;
}

exports.productShareLanding = functions.https.onRequest(async (req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.set('Allow', 'GET, HEAD').status(405).send('Method not allowed');
    return;
  }
  const pathname = req.path || '';
  const match = /^\/(?:p|product)\/([^/]+)\/?$/.exec(pathname);
  let id;
  try {
    id = match && decodeURIComponent(match[1]);
  } catch (_) {
    id = null;
  }
  if (!id || !VALID_ID.test(id)) {
    res.status(404).send('Product link not found');
    return;
  }
  let product = null;
  try {
    const doc = await admin.firestore().collection('products').doc(id).get();
    if (doc.exists && doc.data().is_deleted !== true) product = doc.data();
  } catch (err) {
    console.error('Failed to load product share landing', err);
    res.status(503).send('Product unavailable. Please try again later.');
    return;
  }
  const unavailable = !product;
  const name = String((product && product.productName) || `${APP_NAME} product`).trim().slice(0, 140);
  const price = product && product.generalAttributes ? money(product.generalAttributes.sellingPrice) : '';
  res.set({
    'Content-Type': 'text/html; charset=utf-8',
    'Cache-Control': 'public, max-age=60, s-maxage=120',
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'strict-origin-when-cross-origin',
    'X-Frame-Options': 'DENY',
  });
  res.status(unavailable ? 404 : 200).send(page({
    id, name, price, image: product && product.mainImage, unavailable,
  }));
});

// Export pure helpers for local tests without access to Firebase credentials.
exports._htmlEscape = escapeHtml;
exports._page = page;
