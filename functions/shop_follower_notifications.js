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

exports.sendShopFollowerNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Login required.");
  }

  const shopId = String(data.shopId || "").trim();
  const title = String(data.title || "").trim();
  const message = String(data.message || "").trim();
  const type = String(data.type || "shop_update").trim();
  if (!shopId || shopId.includes("/") || shopId.length>128 || !title || !message) {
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
  const useTopic=process.env.SHOP_TOPIC_SEND==="true";
  const service=useTopic?require('./broadcast'):null;
  const topic=useTopic?service.shopTopic(shopId):null;
  const content={title,message,type,shopId,source:"shop",route:"shop_details"};
  const followers = useTopic?null:shopRef.collection("followers")
      .where("notificationsEnabled", "==", true)
      .orderBy(admin.firestore.FieldPath.documentId()).select();

  const reserved = await db.runTransaction(async (tx) => {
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

    if(useTopic) service.feed(tx,db,admin,campaignRef,topic,{...content,shopName:String(shop.shopName||'Shop')});
    tx.update(shopRef, {notificationUsage: used + 1, updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    tx.set(campaignRef, {
      campaignId: campaignRef.id,
      shopId,
      ownerId: context.auth.uid,
      type,
      title,
      message,
      status: useTopic?"published":"sending",delivery:useTopic?"topic":"individual",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return {limit, used: used + 1, shopName: String(shop.shopName || "Shop")};
  });

  if(useTopic){
    const result=await service.send(admin,campaignRef,topic,content);
    return {...result,limit:reserved.limit,used:reserved.used,remaining:reserved.limit-reserved.used};
  }
  // The notification onCreate trigger owns push delivery and device lookup.
  // Keep just one page in memory while delivering the full audience.
  let count = 0;
  let cursor;
  try {
    for (;;) {
      const page = await (cursor ? followers.startAfter(cursor) : followers).limit(400).get();
      for (let i = 0; i < page.size; i += 400) {
        const docs = page.docs.slice(i, i + 400);
        const batch = db.batch();
        for (const doc of docs) {
          const ref = db.collection("users").doc(doc.id)
              .collection("notifications").doc(campaignRef.id);
          batch.set(ref, {
            type, title, message, shopId, shopName: reserved.shopName,
            campaignId: campaignRef.id, isRead: false,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
        count += docs.length;
      }
      if (page.size < 400) break;
      cursor = page.docs[page.size - 1];
    }
  } catch (error) {
    await campaignRef.set({status: "failed", recipientCount: count}, {merge: true});
    throw error;
  }
  await campaignRef.set({
    status: "sent",
    sentAt: admin.firestore.FieldValue.serverTimestamp(),
    recipientCount: count,
    pushDelivery: "notification-trigger",
  }, {merge: true});

  return {
    success: true,
    campaignId: campaignRef.id,
    limit: reserved.limit,
    used: reserved.used,
    remaining: Math.max(0, reserved.limit - reserved.used),
  };
});
