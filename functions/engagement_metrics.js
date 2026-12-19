const functions = require('firebase-functions');
const admin = require('firebase-admin');

const db = admin.firestore();

function requireAuth(context) {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required');
  }
  return context.auth.uid;
}

function safeId(value, max = 180) {
  return String(value || '').trim().slice(0, max);
}

/**
 * Keeps product engagement counters server-owned and idempotent.
 *
 * The client cannot choose a counter delta. The server derives the desired
 * state from the authenticated user's allowed source document:
 *   - wishlistCount: users/{uid}/wishlist/{productId}
 *   - viewCount: users/{uid}/recentViews/{productId} (unique viewer count)
 *   - enquiryCount: productEnquiries/{sourceId}
 *
 * A private state document makes retries harmless and prevents a modified
 * client from repeatedly calling the function to manufacture counters.
 */
exports.updateProductEngagement = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const productId = safeId(data?.productId, 160);
  const metric = safeId(data?.metric, 40);
  const sourceId = safeId(data?.sourceId, 180);

  if (!productId || !['viewCount', 'wishlistCount', 'enquiryCount'].includes(metric)) {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid product or metric.');
  }

  const productRef = db.collection('products').doc(productId);
  let sourceRef;
  let stateRef;
  let mode;

  if (metric === 'wishlistCount') {
    sourceRef = db.collection('users').doc(uid).collection('wishlist').doc(productId);
    stateRef = db.collection('_engagementStates').doc(`wishlist_${uid}_${productId}`);
    mode = 'toggle';
  } else if (metric === 'viewCount') {
    sourceRef = db.collection('users').doc(uid).collection('recentViews').doc(productId);
    stateRef = db.collection('_engagementStates').doc(`view_${uid}_${productId}`);
    mode = 'once';
  } else {
    if (!sourceId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'An enquiry source ID is required.',
      );
    }
    sourceRef = db.collection('productEnquiries').doc(sourceId);
    stateRef = db.collection('_engagementStates').doc(`enquiry_${sourceId}`);
    mode = 'enquiry';
  }

  const result = await db.runTransaction(async (tx) => {
    // Firestore transactions require reads before writes.
    const productSnap = await tx.get(productRef);
    const sourceSnap = await tx.get(sourceRef);
    const stateSnap = await tx.get(stateRef);

    if (!productSnap.exists) {
      throw new functions.https.HttpsError('not-found', 'Product not found.');
    }

    let delta = 0;
    let nextState = false;

    if (mode === 'toggle') {
      const desired = sourceSnap.exists;
      const previous = stateSnap.exists && stateSnap.get('active') === true;
      if (desired !== previous) delta = desired ? 1 : -1;
      nextState = desired;
    } else if (mode === 'once') {
      if (!sourceSnap.exists) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'Record the product view before updating analytics.',
        );
      }
      const source = sourceSnap.data() || {};
      if (String(source.productId || '') !== productId || String(source.shopId || '') !== String(productSnap.get('shopId') || '')) {
        throw new functions.https.HttpsError('permission-denied', 'View source does not match this product.');
      }
      const previous = stateSnap.exists && stateSnap.get('active') === true;
      if (!previous) delta = 1;
      nextState = true;
    } else {
      if (!sourceSnap.exists) {
        throw new functions.https.HttpsError('failed-precondition', 'Enquiry not found.');
      }
      const source = sourceSnap.data() || {};
      if (String(source.userUid || '') !== uid || String(source.productId || '') !== productId) {
        throw new functions.https.HttpsError('permission-denied', 'Enquiry source does not belong to this user/product.');
      }
      const previous = stateSnap.exists && stateSnap.get('active') === true;
      if (!previous) delta = 1;
      nextState = true;
    }

    // Replayed events still pass source checks but need no heartbeat write.
    if (delta === 0) return {delta, active: nextState};
    const current = Number(productSnap.get(`generalAttributes.${metric}`) || 0);
    const next = Math.max(0, current + delta);
    tx.update(productRef, {
      [`generalAttributes.${metric}`]: next,
      'generalAttributes.analyticsUpdatedAt': admin.firestore.FieldValue.serverTimestamp(),
    });

    tx.set(stateRef, {
      uid,
      productId,
      metric,
      sourceId: mode === 'enquiry' ? sourceId : null,
      active: nextState,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});

    return {delta, active: nextState};
  });

  return {success: true, ...result};
});
