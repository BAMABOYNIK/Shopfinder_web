'use strict';

const functions = require('firebase-functions');
const admin = require('firebase-admin');
const brand = require('./app_branding.json');
const {_escapeHtml: escape} = require('./product_share_landing');

async function findVisibleShop(db, code) {
  const users = await db.collection('users').where('referralCode', '==', code).limit(1).get();
  if (users.empty) return null;
  const owner = users.docs[0];
  const shops = await db.collection('shops').where('ownerId', '==', owner.id).get();
  return shops.docs.find(doc => {
    const s = doc.data();
    return s.is_deleted !== true && String(s.activePackageId || '').trim() &&
      String(s.packageStatus || '').trim().toLowerCase() === 'active' &&
      s.packageExpiryDate?.toMillis?.() > Date.now();
  });
}

function documentPage(title, content) {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escape(title)}</title><style>
*{box-sizing:border-box}body{margin:0;background:#f5f7fa;color:#182538;font:1rem/1.5 system-ui,sans-serif}
main,dialog{padding:1.5rem;background:white;border:1px solid #d9e1ea;border-radius:1rem}
main{max-width:42rem;margin:8vh auto}h1{line-height:1.2;overflow-wrap:anywhere}
a{color:#1459aa}.button,button{display:inline-block;font:inherit;border-radius:.6rem;padding:.7rem 1rem;cursor:pointer}
.button{background:#1559a7;color:white;text-decoration:none}button{background:white;border:1px solid #bccbd9}
dialog{max-width:min(28rem,92vw)}dialog::backdrop{background:#18253880}
[hidden]{display:none}ul{padding-left:1.4rem}li{margin:.65rem 0}
</style></head><body><main>${content}</main></body></html>`;
}

function destinations(code, android) {
  const web = new URL('/register', brand.webBaseUrl);
  const play = new URL(brand.playStoreUrl);
  if (code) {
    web.searchParams.set('ref_code', code);
    play.searchParams.set('referrer', 'ref_code=' + code);
  }
  const app = new URL(web.pathname + web.search, brand.appBaseUrl);
  const intent = 'intent://' + app.host + app.pathname + app.search +
    '#Intent;scheme=https;package=' + play.searchParams.get('id') +
    ';S.browser_fallback_url=' + encodeURIComponent(play.href) + ';end';
  return {primary: android ? intent : web.href, original: android ? play.href : web.href};
}

function invitation(shop, code, links, android) {
  const browserPath = '/browse-shop/' + code;
  return documentPage(shop.shopName || brand.name, `
<h1>Open ${escape(shop.shopName || 'this shop')} in ${escape(brand.name)}</h1>
<p>${android ? 'Continue in the app, or install it from Google Play.' : 'Continue in the web app to use your account.'}</p>
<a class="button" id="app" href="${escape(links.primary)}">${android ? 'Open or install ' : 'Continue on the web with '}${escape(brand.name)}</a>
<button id="later" hidden>Not now</button>
<noscript><p><a href="${browserPath}">Or view shop in browser</a></p></noscript>
<dialog id="offer" aria-labelledby="offer-title"><h2 id="offer-title">Or view shop in browser</h2>
<p>You can browse this shop without signing in.</p><a class="button" href="${browserPath}">View shop in browser</a>
<button id="close">Close</button></dialog>
<script>
const offer = document.getElementById('offer');
const later = document.getElementById('later');
let timer;
function showOffer() {
  if (document.visibilityState === 'visible' && !offer.open) offer.showModal();
}
function afterAttempt() {
  if (history.state?.shopAttempt === location.pathname + location.search) showOffer();
}
later.hidden = false;
later.onclick = showOffer;
document.getElementById('app').onclick = () => {
  history.replaceState({shopAttempt: location.pathname + location.search}, '');
  clearTimeout(timer);
  timer = setTimeout(afterAttempt, 1600);
};
function clearAttempt() {
  clearTimeout(timer);
  history.replaceState(null, '');
}
offer.addEventListener('close', clearAttempt);
document.getElementById('close').onclick = () => offer.close();
window.addEventListener('pageshow', afterAttempt);
window.addEventListener('focus', afterAttempt);
document.addEventListener('visibilitychange', afterAttempt);
</script>`);
}

async function storefront(db, shop) {
  const data = shop.data();
  const products = await db.collection('products').where('shopId', '==', shop.id).get();
  const items = products.docs.filter(doc => doc.data().is_deleted !== true).map(doc => {
    const p = doc.data();
    return '<li><a href="/p/' + encodeURIComponent(doc.id) + '">' +
      escape(p.productName || 'View product') + '</a></li>';
  });
  return documentPage(data.shopName || brand.name, `<h1>${escape(data.shopName || 'Shop')}</h1>
<p>${escape(data.description || data.shopDescription || '')}</p><h2>Products</h2>
${items.length ? '<ul>' + items.join('') + '</ul>' : '<p>No products listed yet.</p>'}`);
}

exports.referralShopLanding = functions.https.onRequest(async (req, res) => {
  res.set('Cache-Control', 'private, no-store');
  if (!['GET', 'HEAD'].includes(req.method)) {
    return res.set('Allow', 'GET, HEAD').status(405).send('Method not allowed');
  }
  const register = req.path === '/register';
  const match = /^\/browse-shop\/([A-Z0-9]{8})\/?$/.exec(req.path);
  const raw = register ? req.query.ref_code || req.query.ref : match?.[1];
  const code = typeof raw === 'string' ? raw.trim().toUpperCase() : '';
  const valid = /^[A-Z0-9]{8}$/.test(code);
  const android = /Android/i.test(req.get('user-agent') || '');
  const links = destinations(valid ? code : null, android);
  try {
    const db = admin.firestore();
    const shop = (register || match) && valid && await findVisibleShop(db, code);
    if (register && !shop) return res.redirect(302, links.original);
    if (!shop) return res.status(404).send('This shop is currently unavailable.');
    return res.type('html').send(register ?
      invitation(shop.data(), code, links, android) : await storefront(db, shop));
  } catch (error) {
    console.error('Shop QR lookup failed', error);
    if (register) return res.redirect(302, links.original);
    return res.status(503).send('Unable to load this shop. Please try again.');
  }
});
