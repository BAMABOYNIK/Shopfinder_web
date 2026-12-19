const {name: APP_NAME} = require("./app_branding.json");
const crypto = require('crypto');
const functions = require('firebase-functions');
const admin = require('firebase-admin');

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
const Timestamp = admin.firestore.Timestamp;

const USER_ROLES = new Set(['customer', 'shopkeeper']);
const REFERRAL_CHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
const USERNAME_SYMBOLS = '@#$%&*!';

function requireAuth(context) {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Login required.');
  }
  return context.auth.uid;
}

function cleanText(value, maxLength = 200) {
  return String(value ?? '').trim().slice(0, maxLength);
}

function randomInt(max) {
  return crypto.randomInt(0, max);
}

function randomChars(chars, length) {
  let result = '';
  for (let i = 0; i < length; i += 1) {
    result += chars[randomInt(chars.length)];
  }
  return result;
}

function usernameCandidate(fullName) {
  const letters = cleanText(fullName, 100).replace(/[^A-Za-z]/g, '');
  let namePart = letters.slice(0, 3);
  namePart = (namePart + 'XXX').slice(0, 3);
  namePart = namePart.charAt(0).toUpperCase() + namePart.slice(1).toLowerCase();

  const upper = String.fromCharCode(65 + randomInt(26));
  const lower = String.fromCharCode(97 + randomInt(26));
  const number = randomInt(10);
  const symbol = USERNAME_SYMBOLS[randomInt(USERNAME_SYMBOLS.length)];
  const tail = 10 + randomInt(89);
  return `USR${upper}${lower}${number}${symbol}${namePart}${tail}`;
}

async function generateUniqueUsername(fullName) {
  for (let attempt = 0; attempt < 30; attempt += 1) {
    const username = usernameCandidate(fullName);
    const match = await db.collection('users')
      .where('username', '==', username)
      .limit(1)
      .get();
    if (match.empty) return username;
  }
  throw new functions.https.HttpsError(
    'resource-exhausted',
    'Could not allocate a username. Please try again.',
  );
}

async function generateUniqueReferralCode() {
  for (let attempt = 0; attempt < 30; attempt += 1) {
    const code = randomChars(REFERRAL_CHARS, 8);
    const match = await db.collection('users')
      .where('referralCode', '==', code)
      .limit(1)
      .get();
    if (match.empty) return code;
  }
  throw new functions.https.HttpsError(
    'resource-exhausted',
    'Could not allocate a referral code. Please try again.',
  );
}

async function findReferrer(code) {
  const normalized = cleanText(code, 8).toUpperCase();
  if (!/^[A-Z0-9]{8}$/.test(normalized)) return null;

  const snap = await db.collection('users')
    .where('referralCode', '==', normalized)
    .limit(1)
    .get();
  return snap.empty ? null : snap.docs[0];
}

async function phoneAlreadyUsed(phone, excludingUid = null) {
  if (!phone || phone === '+91') return false;
  const snap = await db.collection('users')
    .where('phone', '==', phone)
    .limit(2)
    .get();
  return snap.docs.some((doc) => doc.id !== excludingUid);
}

function publicJoinedAt(data) {
  const value = data.createdAt;
  if (value && typeof value.toMillis === 'function') return value.toMillis();
  return 0;
}

exports.validateReferralCode = functions.https.onCall(async (data) => {
  const referrer = await findReferrer(data?.code);
  if (!referrer) return {valid: false};

  const value = referrer.data() || {};
  return {
    valid: true,
    userId: referrer.id,
    fullName: cleanText(value.fullName || `${APP_NAME} user`, 80),
  };
});

function writeReferralFollow(writer, userRef, shopRef, shopData, now) {
  writer.set(userRef.collection('followedShops').doc(shopRef.id), {
    shopId: shopRef.id,
    shopName: shopData.shopName || null,
    shopLogo: shopData.shopLogo || null,
    followedAt: now,
    source: 'referral',
    notificationsEnabled: true,
  });
  writer.set(shopRef.collection('followers').doc(userRef.id), {
    userId: userRef.id,
    followedAt: now,
    source: 'referral',
    notificationsEnabled: true,
  });
}

// Existing accounts can follow the linked shop without changing attribution.
exports.followReferralShop = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const code = String(data?.code ?? '').trim().toUpperCase();
  if (!/^[A-Z0-9]{8}$/.test(code)) return {followed: false};
  const referrer = await findReferrer(code);
  if (!referrer || referrer.id === uid) return {followed: false};

  const userRef = db.collection('users').doc(uid);
  return db.runTransaction(async (tx) => {
    const user = (await tx.get(userRef)).data();
    if (!user || user.is_deleted || user.isVerified === false) {
      throw new functions.https.HttpsError('permission-denied', 'Account unavailable.');
    }
    const owner = (await tx.get(referrer.ref)).data();
    if (!owner || owner.referralCode !== code || owner.is_deleted || !owner.shopId) {
      return {followed: false};
    }
    const shopRef = db.collection('shops').doc(owner.shopId);
    const shop = (await tx.get(shopRef)).data();
    if (!shop || shop.is_deleted || shop.ownerId !== referrer.id) {
      return {followed: false};
    }

    // A repeated scan must preserve the original follow date and mute settings.
    const existing = await tx.get(userRef.collection('followedShops').doc(shopRef.id));
    if (!existing.exists) {
      writeReferralFollow(tx, userRef, shopRef, shop, Timestamp.now());
    }
    return {followed: true};
  });
});

exports.createUserProfile = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const userRef = db.collection('users').doc(uid);
  const existing = await userRef.get();
  if (existing.exists) return {success: true, alreadyExists: true};

  const fullName = cleanText(data?.fullName, 80);
  const role = cleanText(data?.role, 20).toLowerCase();
  const dob = cleanText(data?.dob, 20);
  const rawPhone = cleanText(data?.phone, 30);
  const phone = rawPhone === '+91' ? '' : rawPhone;
  const email = cleanText(context.auth.token.email, 200).toLowerCase();

  if (fullName.length < 2) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Please enter your full name.',
    );
  }
  if (!USER_ROLES.has(role)) {
    throw new functions.https.HttpsError('invalid-argument', 'Invalid account role.');
  }
  if (await phoneAlreadyUsed(phone, uid)) {
    throw new functions.https.HttpsError(
      'already-exists',
      'This mobile number is already registered.',
    );
  }

  const username = await generateUniqueUsername(fullName);
  const ownReferralCode = await generateUniqueReferralCode();
  const submittedReferral = cleanText(data?.referralCode, 8).toUpperCase();
  const referrer = submittedReferral ? await findReferrer(submittedReferral) : null;

  if (submittedReferral && !referrer) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'The referral code is not valid.',
    );
  }
  if (referrer && referrer.id === uid) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'You cannot refer yourself.',
    );
  }

  const referrerData = referrer?.data() || {};
  const now = Timestamp.now();
  const profile = {
    userId: uid,
    fullName,
    username,
    referralCode: ownReferralCode,
    referredBy: referrer ? submittedReferral : null,
    referredByUserId: referrer ? referrer.id : null,
    email,
    phone,
    dob,
    fcmToken: null,
    role,
    profileImage: context.auth.token.picture || null,
    address: data?.address && typeof data.address === 'object' ? data.address : null,
    shopId: null,
    isVerified: true,
    is_deleted: false,
    createdAt: now,
    updatedAt: now,
  };

  const batch = db.batch();
  batch.create(userRef, profile);

  // Referral-follow is also trusted server work. It does not expose the
  // referrer's private user document to the registering client.
  const referrerShopId = cleanText(referrerData.shopId, 100);
  if (referrer && referrerShopId) {
    const shopRef = db.collection('shops').doc(referrerShopId);
    const shopSnap = await shopRef.get();
    if (shopSnap.exists && shopSnap.data()?.ownerId === referrer.id) {
      const shopData = shopSnap.data() || {};
      writeReferralFollow(batch, userRef, shopRef, shopData, now);
    }
  }

  await batch.commit();
  return {success: true};
});

exports.applyReferral = functions.https.onCall(async (data, context) => {
  const uid = requireAuth(context);
  const code = cleanText(data?.code, 8).toUpperCase();
  const referrer = await findReferrer(code);
  if (!referrer) {
    throw new functions.https.HttpsError('not-found', 'Invalid referral code.');
  }
  if (referrer.id === uid) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'You cannot refer yourself.',
    );
  }

  const userRef = db.collection('users').doc(uid);
  const userSnap = await userRef.get();
  if (!userSnap.exists) {
    throw new functions.https.HttpsError('not-found', 'User profile not found.');
  }
  const current = userSnap.data() || {};
  if (current.referredByUserId || current.referredBy) {
    throw new functions.https.HttpsError(
      'already-exists',
      'A referral has already been applied.',
    );
  }

  await userRef.update({
    referredBy: code,
    referredByUserId: referrer.id,
    referredAt: Timestamp.now(),
    updatedAt: Timestamp.now(),
  });
  return {success: true};
});

exports.getReferralNetwork = functions.https.onCall(async (_, context) => {
  const uid = requireAuth(context);
  const users = db.collection('users');
  const level1Snap = await users.where('referredByUserId', '==', uid)
    .orderBy('createdAt', 'desc').select('fullName', 'createdAt').get();
  const summary = (doc) => {
    const value = doc.data();
    return {uid: doc.id, name: cleanText(value.fullName || 'User', 80),
      joinedAt: publicJoinedAt(value)};
  };
  const level1 = level1Snap.docs.map(doc => ({...summary(doc), level2: []}));
  // Group direct referrals so empty branches share a single query.
  for (let start = 0; start < level1.length; start += 10) {
    const parents = new Map(level1.slice(start, start + 10).map(p => [p.uid, p]));
    const children = await users.where('referredByUserId', 'in', [...parents.keys()])
      .select('referredByUserId', 'fullName', 'createdAt').get();
    for (const doc of children.docs) {
      const parent = parents.get(doc.data().referredByUserId);
      if (parent) parent.level2.push(summary(doc));
    }
  }
  return {level1};
});

exports.cleanupMyLegacyPassword = functions.https.onCall(async (_, context) => {
  const uid = requireAuth(context);
  const ref = db.collection('users').doc(uid);
  const snap = await ref.get();
  if (!snap.exists || !Object.prototype.hasOwnProperty.call(snap.data() || {}, 'password')) {
    return {success: true, cleaned: false};
  }

  await ref.update({
    password: FieldValue.delete(),
    updatedAt: Timestamp.now(),
  });
  return {success: true, cleaned: true};
});
