"use strict";

const functions = require("firebase-functions");
const admin = require("firebase-admin");
const {rechargeEvents, expiryEvent, createOnce} = require("./package_notification_events");
const db = admin.firestore();

// Observe backend changes regardless of whether checkout started on web or mobile.
// Re-read current state inside the transaction to avoid stale/out-of-order events.
exports.notifyRechargeStatus = functions.runWith({failurePolicy: true})
    .firestore.document("recharges/{rechargeId}").onWrite(async (change, context) => {
      if (!change.after.exists) return null;
      return db.runTransaction(async (tx) => {
        const latest = await tx.get(change.after.ref);
        if (!latest.exists) return null;
        const recharge = latest.data() || {};
        if (!recharge.ownerId || !recharge.shopId) return null;
        const shop = await tx.get(db.collection("shops").doc(recharge.shopId));
        if (!shop.exists || shop.data().ownerId !== recharge.ownerId) return null;
        let packageName = recharge.packageName || "your package";
        if (recharge.packageId) {
          const plan = await tx.get(db.collection("packages").doc(recharge.packageId));
          if (plan.exists) packageName = plan.data().name || packageName;
        }
        const events = rechargeEvents(recharge, packageName);
        const refs = events.map((event) => db.collection("users").doc(recharge.ownerId)
            .collection("notifications").doc(`recharge_${context.params.rechargeId}_${event.type}`));
        // Firestore transactions require all reads before the first write.
        const receipts = events.map((event) => change.after.ref.collection("notificationReceipts").doc(event.type));
        const existing = await Promise.all(receipts.map((ref) => tx.get(ref)));
        events.forEach((event, index) => {
          if (existing[index].exists) return;
          tx.create(receipts[index], {notificationId: refs[index].id});
          tx.create(refs[index], {
            ...event, shopId: recharge.shopId, packageId: recharge.packageId || "",
            rechargeId: context.params.rechargeId, isRead: false,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        });
        return null;
      });
    });

// Paginated scan uses the automatic document-ID index; no compound index needed.
// Existing expiry is not rewritten and existing entitlement behavior is preserved.
exports.notifyPackageExpiry = functions.runWith({timeoutSeconds: 540})
    .pubsub.schedule("0 9 * * *").timeZone("Asia/Kolkata").onRun(async () => {
      const nowMillis = Date.now();
      let cursor = null;
      for (;;) {
        let query = db.collection("shops").orderBy(admin.firestore.FieldPath.documentId()).limit(200);
        if (cursor) query = query.startAfter(cursor);
        const page = await query.get();
        if (page.empty) break;
        for (const document of page.docs) {
          if (!expiryEvent(document.data(), nowMillis)) continue;
          await db.runTransaction(async (tx) => {
            const current = await tx.get(document.ref);
            if (!current.exists) return;
            const shop = current.data();
            const event = expiryEvent(shop, nowMillis);
            if (!event || !shop.ownerId) return;
            const ref = db.collection("users").doc(shop.ownerId).collection("notifications")
                .doc(`package_${document.id}_${event.expiryMillis}_${event.type}`);
            const receipt = document.ref.collection("packageNotificationReceipts")
                .doc(`${event.expiryMillis}_${event.type}`);
            await createOnce(tx, ref, {
              ...event, shopId: document.id, packageId: shop.activePackageId || "",
              isRead: false, createdAt: admin.firestore.FieldValue.serverTimestamp(),
            }, receipt);
          });
        }
        cursor = page.docs[page.docs.length - 1];
        if (page.size < 200) break;
      }
      return null;
    });
