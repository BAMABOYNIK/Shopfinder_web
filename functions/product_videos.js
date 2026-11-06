// 20-second, one-per-product videos. All quota and published video fields are
// server-owned. Client uploads are allowed only for a reserved, single-use path.
const functions = require('firebase-functions');
const admin = require('firebase-admin');
const crypto = require('crypto');
const db = admin.firestore();
const bucket = admin.storage().bucket();
const MAX_BYTES = 25 * 1024 * 1024;
const MAX_SECONDS = 20;
const RESERVATION_MS = 60 * 60 * 1000;
const fail = (code, message) => new functions.https.HttpsError(code, message);

function authShop(ctx, shop) {
  if (!ctx.auth) throw fail('unauthenticated', 'Sign in to manage videos.');
  if (!shop || shop.ownerId !== ctx.auth.uid) throw fail('permission-denied', 'This is not your shop.');
}
function ids(data) {
  const shopId = String(data?.shopId || '');
  const productId = String(data?.productId || '');
  if (!/^[a-zA-Z0-9_-]{1,120}$/.test(shopId) || !/^[a-zA-Z0-9_-]{1,120}$/.test(productId)) {
    throw fail('invalid-argument', 'Invalid shop or product ID.');
  }
  return {shopId, productId};
}
function pathFor(shopId, productId, token) {
  return `products/videos/${shopId}/${productId}/${token}.mp4`;
}
function active(shop) {
  return shop.packageStatus === 'active' &&
    shop.packageExpiryDate?.toMillis?.() > Date.now();
}
function existsVideo(product) {
  return typeof product.videoStoragePath === 'string' && product.videoStoragePath.length > 0;
}
function stale(product) {
  return !!product.videoPendingToken &&
    (!product.videoPendingAt?.toMillis ||
      Date.now() - product.videoPendingAt.toMillis() >= RESERVATION_MS);
}
async function deleteQuietly(path) {
  if (!path) return;
  try { await bucket.file(path).delete({ignoreNotFound: true}); }
  catch (e) { console.warn('Video cleanup failed:', path, e.message); }
}

const {mp4DurationSeconds} = require('./mp4_duration');

exports.beginProductVideo = functions.https.onCall(async (data, context) => {
  const {shopId, productId} = ids(data);
  const shopRef = db.collection('shops').doc(shopId);
  const productRef = db.collection('products').doc(productId);
  const result = await db.runTransaction(async (tx) => {
    const shopSnap = await tx.get(shopRef);
    const productSnap = await tx.get(productRef);
    if (!shopSnap.exists || !productSnap.exists) throw fail('not-found', 'Shop/product not found.');
    const shop = shopSnap.data();
    const product = productSnap.data();
    authShop(context, shop);
    if (product.shopId !== shopId || product.is_deleted === true || product.isDeleted === true) {
      throw fail('failed-precondition', 'Product is unavailable.');
    }
    if (!active(shop)) throw fail('failed-precondition', 'An active package is required.');
    // Existing subscriptions are supported even before their next recharge.
    let limit = Number(shop.videoLimit || 0);
    if (!limit && shop.activePackageId) {
      const pkg = await tx.get(db.collection('packages').doc(shop.activePackageId));
      limit = Number(pkg.data()?.videoLimit || 0);
    }
    if (!Number.isInteger(limit) || limit < 1) {
      throw fail('failed-precondition', 'Video quota not configured for this package.');
    }
    if (product.videoPendingToken && !stale(product)) {
      throw fail('already-exists', 'A video upload is already in progress. Retry in a moment.');
    }
    const hadVideo = existsVideo(product);
    let used = Math.max(0, Number(shop.videoUsed || 0));
    if (stale(product) && product.videoPendingWasNew && !hadVideo) used = Math.max(0, used - 1);
    if (!hadVideo && used >= limit) {
      throw fail('resource-exhausted', `Video limit reached (${used}/${limit}). Delete a video or upgrade.`);
    }
    const expiredToken = stale(product) ? product.videoPendingToken : null;
    const token = crypto.randomUUID();
    tx.update(productRef, {
      videoPendingToken: token,
      videoPendingAt: admin.firestore.Timestamp.now(),
      videoPendingWasNew: !hadVideo,
    });
    tx.update(shopRef, {videoUsed: used + (hadVideo ? 0 : 1), videoLimit: limit});
    return {token, limit, used: used + (hadVideo ? 0 : 1), expiredToken};
  });
  if (result.expiredToken) {
    await deleteQuietly(pathFor(shopId, productId, result.expiredToken));
  }
  delete result.expiredToken;
  return result;
});

exports.completeProductVideo = functions.runWith({timeoutSeconds: 120, memory: '512MB'})
  .https.onCall(async (data, context) => {
    const {shopId, productId} = ids(data);
    const token = String(data?.token || '');
    if (!/^[a-f0-9-]{36}$/.test(token)) throw fail('invalid-argument', 'Invalid upload token.');
    const shopRef = db.collection('shops').doc(shopId);
    const productRef = db.collection('products').doc(productId);
    const [shopSnap, productSnap] = await Promise.all([shopRef.get(), productRef.get()]);
    authShop(context, shopSnap.data());
    if (productSnap.data()?.videoPendingToken !== token || productSnap.data()?.shopId !== shopId) {
      throw fail('failed-precondition', 'Video reservation expired or changed.');
    }
    const path = pathFor(shopId, productId, token);
    const file = bucket.file(path);
    let meta;
    try { [meta] = await file.getMetadata(); }
    catch (_) { throw fail('not-found', 'Video upload not found.'); }
    if (Number(meta.size) > MAX_BYTES || Number(meta.size) < 512 ||
        !['video/mp4', 'video/quicktime', 'video/x-m4v'].includes(meta.contentType)) {
      throw fail('invalid-argument', 'Invalid video format or file size (maximum 25 MB).');
    }
    const [buffer] = await file.download();
    const seconds = mp4DurationSeconds(buffer);
    if (!Number.isFinite(seconds) || seconds <= 0 || seconds > MAX_SECONDS) {
      throw fail('invalid-argument', 'Video must be a valid MP4/MOV file of 20 seconds or less.');
    }
    let downloadToken = meta.metadata?.firebaseStorageDownloadTokens?.split(',')[0];
    if (!downloadToken) {
      downloadToken = crypto.randomUUID();
      await file.setMetadata({metadata: {...(meta.metadata || {}), firebaseStorageDownloadTokens: downloadToken}});
    }
    const url = `https://firebasestorage.googleapis.com/v0/b/${bucket.name}/o/${encodeURIComponent(path)}?alt=media&token=${downloadToken}`;
    const oldPath = await db.runTransaction(async (tx) => {
      const [s, p] = await Promise.all([tx.get(shopRef), tx.get(productRef)]);
      authShop(context, s.data());
      const product = p.data();
      if (!p.exists || product.shopId !== shopId || product.is_deleted ||
          product.videoPendingToken !== token) {
        throw fail('failed-precondition', 'Product or upload reservation changed.');
      }
      const old = product.videoStoragePath || '';
      tx.update(productRef, {
        videoUrl: url,
        videoStoragePath: path,
        videoDuration: Number(seconds.toFixed(2)),
        videoPendingToken: admin.firestore.FieldValue.delete(),
        videoPendingAt: admin.firestore.FieldValue.delete(),
        videoPendingWasNew: admin.firestore.FieldValue.delete(),
        updatedAt: admin.firestore.Timestamp.now(),
      });
      return old;
    });
    if (oldPath && oldPath !== path) await deleteQuietly(oldPath);
    return {success: true, videoUrl: url, duration: seconds};
  });

exports.cancelProductVideo = functions.https.onCall(async (data, context) => {
  const {shopId, productId} = ids(data);
  const token = String(data?.token || '');
  const shopRef = db.collection('shops').doc(shopId);
  const productRef = db.collection('products').doc(productId);
  const removed = await db.runTransaction(async (tx) => {
    const [s, p] = await Promise.all([tx.get(shopRef), tx.get(productRef)]);
    authShop(context, s.data());
    if (!p.exists || p.data().shopId !== shopId || p.data().videoPendingToken !== token) return false;
    const prod = p.data();
    if (prod.videoPendingWasNew && !existsVideo(prod)) {
      tx.update(shopRef, {videoUsed: Math.max(0, Number(s.data().videoUsed || 0) - 1)});
    }
    tx.update(productRef, {
      videoPendingToken: admin.firestore.FieldValue.delete(),
      videoPendingAt: admin.firestore.FieldValue.delete(),
      videoPendingWasNew: admin.firestore.FieldValue.delete(),
    });
    return true;
  });
  if (removed && /^[a-f0-9-]{36}$/.test(token)) await deleteQuietly(pathFor(shopId, productId, token));
  return {success: true};
});

async function clearVideo(shopId, productId, ctx) {
  const shopRef = db.collection('shops').doc(shopId);
  const productRef = db.collection('products').doc(productId);
  const paths = await db.runTransaction(async (tx) => {
    const [s, p] = await Promise.all([tx.get(shopRef), tx.get(productRef)]);
    if (!s.exists || !p.exists) throw fail('not-found', 'Product not found.');
    if (ctx) authShop(ctx, s.data());
    const prod = p.data();
    if (prod.shopId !== shopId) throw fail('permission-denied', 'Incorrect shop.');
    const usedSlot = existsVideo(prod) || !!prod.videoPendingWasNew;
    if (usedSlot) tx.update(shopRef, {videoUsed: Math.max(0, Number(s.data().videoUsed || 0) - 1)});
    tx.update(productRef, {
      videoUrl: admin.firestore.FieldValue.delete(),
      videoStoragePath: admin.firestore.FieldValue.delete(),
      videoDuration: admin.firestore.FieldValue.delete(),
      videoPendingToken: admin.firestore.FieldValue.delete(),
      videoPendingAt: admin.firestore.FieldValue.delete(),
      videoPendingWasNew: admin.firestore.FieldValue.delete(),
      updatedAt: admin.firestore.Timestamp.now(),
    });
    return [prod.videoStoragePath || '', prod.videoPendingToken ?
      pathFor(shopId, productId, prod.videoPendingToken) : ''];
  });
  await Promise.all(paths.filter(Boolean).map(deleteQuietly));
  return {success: true};
}

exports.removeProductVideo = functions.https.onCall(async (data, context) => {
  const {shopId, productId} = ids(data);
  return clearVideo(shopId, productId, context);
});

// Existing screens soft-delete via a client Firestore write; release the slot
// even in that workflow, without rewriting the app's product deletion logic.
exports.cleanupVideoForDeletedProduct = functions.firestore.document('products/{productId}')
  .onUpdate(async (change, context) => {
    const old = change.before.data();
    const now = change.after.data();
    if ((old.is_deleted === true || old.isDeleted === true) ||
        !(now.is_deleted === true || now.isDeleted === true) ||
        (!existsVideo(now) && !now.videoPendingToken)) return;
    await clearVideo(now.shopId, context.params.productId, null);
  });

// Recover slots after app termination, failed uploads or abandoned recordings.
exports.expireProductVideoReservations = functions.pubsub.schedule('every 60 minutes')
  .onRun(async () => {
    const cutoff = admin.firestore.Timestamp.fromMillis(Date.now() - RESERVATION_MS);
    const pending = await db.collection('products').where('videoPendingAt', '<', cutoff).limit(150).get();
    for (const doc of pending.docs) {
      const p = doc.data();
      const token = p.videoPendingToken;
      if (!token) continue;
      const ref = db.collection('shops').doc(p.shopId);
      const wasCancelled = await db.runTransaction(async (tx) => {
        const [shop, product] = await Promise.all([tx.get(ref), tx.get(doc.ref)]);
        if (!shop.exists || !product.exists || product.data().videoPendingToken !== token || !stale(product.data())) return false;
        if (product.data().videoPendingWasNew && !existsVideo(product.data())) {
          tx.update(ref, {videoUsed: Math.max(0, Number(shop.data().videoUsed || 0) - 1)});
        }
        tx.update(doc.ref, {
          videoPendingToken: admin.firestore.FieldValue.delete(),
          videoPendingAt: admin.firestore.FieldValue.delete(),
          videoPendingWasNew: admin.firestore.FieldValue.delete(),
        });
        return true;
      });
      if (wasCancelled) await deleteQuietly(pathFor(p.shopId, doc.id, token));
    }
    return null;
  });
