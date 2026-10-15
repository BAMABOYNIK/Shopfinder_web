const functions = require("firebase-functions");
const admin = require("firebase-admin");

const db = admin.firestore();
const allowedTypes = new Set([
  "shop_update",
  "shop_offer",
  "shop_new_product",
  "shop_restock",
  "shop_announcement",
]);

function asInt(value) {
  const parsed = Number.parseInt(String(value ?? 0), 10);
  return Number.isFinite(parsed) ? parsed : 0;
}

function chunks(values, size) {
  const output = [];
  for (let i = 0; i < values.length; i += size) output.push(values.slice(i, i + size));
  return output;
}

exports.sendShopFollowerNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Login required.");
  }

  const shopId = String(data.shopId || "").trim();
  const title = String(data.title || "").trim();
  const message = String(data.message || "").trim();
  const type = String(data.type || "shop_update").trim();
  if (!shopId || !title || !message) {
    throw new functions.https.HttpsError("invalid-argument", "shopId, title and message are required.");
  }
  if (title.length > 60 || message.length > 250) {
    throw new functions.https.HttpsError("invalid-argument", "Title must be <= 60 and message <= 250 characters.");
  }
  if (!allowedTypes.has(type)) {
    throw new functions.https.HttpsError("invalid-argument", "Unsupported shop notification type.");
  }

  const shopRef = db.collection("shops").doc(shopId);
  const campaignRef = shopRef.collection("notificationCampaigns").doc();
  let reserved = {limit: 0, used: 0, shopName: "Shop"};

  await db.runTransaction(async (tx) => {
    const shopDoc = await tx.get(shopRef);
    if (!shopDoc.exists) throw new functions.https.HttpsError("not-found", "Shop not found.");
    const shop = shopDoc.data();
    if (shop.ownerId !== context.auth.uid) {
      throw new functions.https.HttpsError("permission-denied", "Only the shop owner can notify followers.");
    }
    if (shop.packageStatus !== "active") {
      throw new functions.https.HttpsError("failed-precondition", "An active recharge package is required.");
    }
    if (shop.packageExpiryDate && shop.packageExpiryDate.toMillis() < Date.now()) {
      throw new functions.https.HttpsError("failed-precondition", "The active package has expired.");
    }

    const limits = shop.categoryLimits || {};
    const limit = asInt(limits.notifications);
    const used = asInt(shop.notificationUsage);
    if (limit <= 0) {
      throw new functions.https.HttpsError("failed-precondition", "This package does not include follower notifications.");
    }
    if (used >= limit) {
      throw new functions.https.HttpsError("resource-exhausted", "Package follower-notification limit reached.");
    }

    reserved = {limit, used: used + 1, shopName: String(shop.shopName || "Shop")};
    tx.update(shopRef, {notificationUsage: used + 1, updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    tx.set(campaignRef, {
      campaignId: campaignRef.id,
      shopId,
      ownerId: context.auth.uid,
      type,
      title,
      message,
      status: "sending",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  const followers = await shopRef.collection("followers")
      .where("notificationsEnabled", "==", true).get();
  const userIds = followers.docs.map((doc) => doc.id);

  // In-app notification creation. Keep each batch below Firestore's 500-write limit.
  for (const userChunk of chunks(userIds, 400)) {
    const batch = db.batch();
    for (const uid of userChunk) {
      const notificationRef = db.collection("users").doc(uid).collection("notifications").doc(campaignRef.id);
      batch.set(notificationRef, {
        type,
        title,
        message,
        shopId,
        shopName: reserved.shopName,
        campaignId: campaignRef.id,
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      }, {merge: true});
    }
    await batch.commit();
  }

  // Read registered device tokens and send in FCM-safe chunks of 500.
  const tokenEntries = [];
  for (const userChunk of chunks(userIds, 50)) {
    const tokenSnaps = await Promise.all(userChunk.map((uid) =>
      db.collection("users").doc(uid).collection("fcmTokens").get()));
    tokenSnaps.forEach((snap, index) => {
      const uid = userChunk[index];
      snap.docs.forEach((doc) => {
        const token = doc.data().token;
        if (token) tokenEntries.push({uid, token});
      });
    });
  }

  let pushSuccessCount = 0;
  let pushFailureCount = 0;
  for (const tokenChunk of chunks(tokenEntries, 500)) {
    if (tokenChunk.length === 0) continue;
    const response = await admin.messaging().sendEachForMulticast({
      tokens: tokenChunk.map((item) => item.token),
      notification: {title, body: message},
      data: {type, shopId, campaignId: campaignRef.id, route: "shop_details"},
    });
    pushSuccessCount += response.successCount;
    pushFailureCount += response.failureCount;
  }

  await campaignRef.set({
    status: "sent",
    sentAt: admin.firestore.FieldValue.serverTimestamp(),
    recipientCount: userIds.length, // Stored for future analytics; not shown in UI now.
    pushSuccessCount,
    pushFailureCount,
  }, {merge: true});

  return {
    success: true,
    campaignId: campaignRef.id,
    limit: reserved.limit,
    used: reserved.used,
    remaining: Math.max(0, reserved.limit - reserved.used),
  };
});
