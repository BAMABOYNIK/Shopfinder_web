

const functions = require("firebase-functions");
const admin = require("firebase-admin");
const Razorpay = require("razorpay");
const crypto = require("crypto");

admin.initializeApp();
const db = admin.firestore();

function requireAdmin(context) {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "Login required."
    );
  }

  if (context.auth.token.admin !== true) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Admin permission required."
    );
  }

  return context.auth.uid;
}

function cleanText(value, maxLength) {
  if (value === null || value === undefined) {
    return "";
  }

  return String(value).trim().slice(0, maxLength);
}

function chunk(items, size) {
  const result = [];

  for (let i = 0; i < items.length; i += size) {
    result.push(items.slice(i, i + size));
  }

  return result;
}

function requireAdmin(context) {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Admin login required.");
  }
  if (context.auth.token.admin !== true) {
    throw new functions.https.HttpsError("permission-denied", "Admin permission required.");
  }
  return context.auth.uid;
}

function cleanTtext(value, maxLength) {
  return String(value || "").trim().slice(0, maxLength);
}



/**
 * Existing helper retained, but now protected so an arbitrary caller cannot
 * grant admin privileges. An existing admin can promote another Firebase UID.
 */
/*exports.makeAdmin = functions.https.onCall(async (data, context) => {

  const uid = cleanTtext(data && data.uid, 128);
  if (!uid) {
    throw new functions.https.HttpsError("invalid-argument", "uid is required.");
  }
  await admin.auth().setCustomUserClaims(uid, {admin: true});
  return {success: true};
});*/

const walletSystem = require("./wallet_secure_system");
const unionSystem = require("./wallet_withdraw_union_bulk_patch");



const NOTIFICATION_ROUTES = ["notifications", "home", "shop_details", "profile", "orders", "rewards", "settings"];
function validateNotificationNavigation(input) {
  const invalid = (message) => { throw new functions.https.HttpsError("invalid-argument", message); };
  const destination = (value) => {
    const route = value.route || "notifications";
    if (!NOTIFICATION_ROUTES.includes(route)) invalid("Unsupported notification destination.");
    const shopId = cleanText(value.shopId, 128);
    if (route === "shop_details" && (!shopId || shopId.includes("/"))) invalid("A valid shop ID is required.");
    return {route, ...(route === "shop_details" ? {shopId} : {})};
  };
  if (input.buttons !== undefined && !Array.isArray(input.buttons)) invalid("Buttons must be an array.");
  // Admin announcements always provide useful system-alert actions, even if
  // an older admin console sends no buttons. Keep the body-tap destination.
  const defaults = [
    {label: "View", action: "open_page", ...destination(input)},
    {label: "Remind Me Later", action: "remind_later", delayMinutes: 0},
  ];
  const raw = input.buttons && input.buttons.length ? input.buttons : defaults;
  if (raw.length > 3) invalid("At most three buttons are supported.");
  const buttons = raw.map((button, index) => {
    if (!button || typeof button !== "object") invalid("Invalid button.");
    const label = typeof button.label === "string" ? button.label.trim() : "";
    if (!label || label.length > 24) invalid("Button names must contain 1–24 characters.");
    if (!["open_page", "remind_later"].includes(button.action)) invalid("Unsupported button action.");
    if (button.action === "open_page") return {id: `button_${index}`, label, action: button.action, ...destination(button)};
    const delayMinutes = button.delayMinutes === undefined ? 0 : button.delayMinutes;
    const repeatMinutes = button.repeatMinutes === undefined ? 0 : button.repeatMinutes;
    const maxOccurrences = button.maxOccurrences === undefined ? 1 : button.maxOccurrences;
    if (!Number.isInteger(delayMinutes) || delayMinutes < 0 || delayMinutes > 43200 ||
        !Number.isInteger(repeatMinutes) || repeatMinutes < 0 || repeatMinutes > 43200 ||
        (repeatMinutes > 0 && repeatMinutes < 60) ||
        !Number.isInteger(maxOccurrences) || maxOccurrences < 1 || maxOccurrences > 30) invalid("Invalid reminder interval or count.");
    return {id: `button_${index}`, label, action: button.action, delayMinutes, repeatMinutes, maxOccurrences};
  });
  return {...destination(input), buttons};
}

// Admin notification functions below...
/**
 * Creates an in-app notification under users/{uid}/notifications/{campaignId}.
 * ShopFinder's existing sendPushForUserNotification Firestore trigger then
 * delivers the FCM push, so users do not receive duplicate pushes.
 */
exports.sendAdminNotification = functions
    .runWith({timeoutSeconds: 300, memory: "512MB"})
    .https.onCall(async (data, context) => {
      const adminUid = requireAdmin(context);
      const title = cleanText(data && data.title, 60);
      const message = cleanText(data && data.message, 250);
      const audience = cleanText(data && data.audience, 20) || "all";

      if (title.length < 3 || message.length < 3) {
        throw new functions.https.HttpsError(
            "invalid-argument",
            "Title and message must each contain at least 3 characters.",
        );
      }
      if (!["all", "customer", "shopkeeper", "selected"].includes(audience)) {
        throw new functions.https.HttpsError("invalid-argument", "Unsupported audience.");
      }

      const navigation = validateNotificationNavigation(data || {});

      if(process.env.ADMIN_TOPIC_SEND==="true" && audience!=="selected"){
        return require("./broadcast").adminCampaign(db,admin,adminUid,audience,
          {...navigation,title,message,type:"admin_announcement",source:"admin"});
      }
      let userDocs = [];
      if (audience === "selected") {
        const requested = Array.isArray(data && data.userIds) ? data.userIds : [];
        const userIds = [...new Set(requested.map((id) => cleanText(id, 128)).filter(Boolean))];
        if (userIds.length === 0) {
          throw new functions.https.HttpsError("invalid-argument", "Select at least one user.");
        }
        if (userIds.length > 200) {
          throw new functions.https.HttpsError("invalid-argument", "A maximum of 200 selected users is allowed.");
        }
        const snapshots = await Promise.all(userIds.map((uid) => db.collection("users").doc(uid).get()));
        userDocs = snapshots.filter((doc) => doc.exists);
      } else {
        const snapshot = await db.collection("users").get();
        userDocs = snapshot.docs;
      }

      userDocs = userDocs.filter((doc) => {
        const user = doc.data() || {};
        if (user.isDeleted === true || user.is_deleted === true) return false;
        const role = String(user.role || "CUSTOMER").toUpperCase();
        if (audience === "customer") return role === "CUSTOMER" || role === "BOTH";
        if (audience === "shopkeeper") return role === "SHOPKEEPER" || role === "BOTH";
        return true;
      });

      if (userDocs.length === 0) {
        throw new functions.https.HttpsError("failed-precondition", "No users match this audience.");
      }

      const campaignRef = db.collection("adminNotificationCampaigns").doc();
      const now = admin.firestore.FieldValue.serverTimestamp();
      await campaignRef.set({
        campaignId: campaignRef.id,
        ...navigation,
        title,
        message,
        audience,
        recipientCount: userDocs.length,
        createdBy: adminUid,
        status: "sending",
        createdAt: now,
        updatedAt: now,
      });

      try {
        for (const docs of chunk(userDocs, 400)) {
          const batch = db.batch();
          docs.forEach((userDoc) => {
            const notificationRef = db
                .collection("users")
                .doc(userDoc.id)
                .collection("notifications")
                .doc(campaignRef.id);
            batch.set(notificationRef, {
              type: "admin_announcement",
              ...navigation,
              title,
              message,
              campaignId: campaignRef.id,
              source: "admin",
              isRead: false,
              createdAt: admin.firestore.FieldValue.serverTimestamp(),
            });
          });
          await batch.commit();
        }

        await campaignRef.set({
          status: "sent",
          sentAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});

        return {
          success: true,
          campaignId: campaignRef.id,
          recipientCount: userDocs.length,
        };
      } catch (error) {
        await campaignRef.set({
          status: "failed",
          error: cleanText(error && error.message, 500),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});
        console.error("sendAdminNotification failed", error);
        throw new functions.https.HttpsError("internal", "Notification delivery failed.");
      }
    });

exports.listAdminNotificationCampaigns = functions.https.onCall(async (data, context) => {
  requireAdmin(context);
  const rawLimit = Number.parseInt(String((data && data.limit) || 50), 10);
  const limit = Math.min(Math.max(Number.isFinite(rawLimit) ? rawLimit : 50, 1), 100);
  const snapshot = await db
      .collection("adminNotificationCampaigns")
      .orderBy("createdAt", "desc")
      .limit(limit)
      .get();

  return {
    campaigns: snapshot.docs.map((doc) => {
      const value = doc.data() || {};
      return {
        id: doc.id,
        title: String(value.title || ""),
        message: String(value.message || ""),
        audience: String(value.audience || "all"),
        delivery:value.delivery||"individual",
        recipientCount: value.delivery==="topic"?null:Number(value.recipientCount || 0),
        status: String(value.status || "sent"),
        createdAtMillis: value.createdAt && value.createdAt.toMillis
          ? value.createdAt.toMillis()
          : null,
      };
    }),
  };
});

// Prefer environment variables for new deployments, while retaining support
// for the existing Firebase Functions runtime config used by this project.
const razorpayKeyId = process.env.RAZORPAY_KEY_ID;
const razorpayKeySecret = process.env.RAZORPAY_KEY_SECRET;
const razorpayWebhookSecret = process.env.RAZORPAY_WEBHOOK_SECRET;

let razorpayClient = null;

function getRazorpayClient() {
  if (!razorpayKeyId || !razorpayKeySecret) {
    throw new functions.https.HttpsError(
        "failed-precondition",
        "Razorpay is not configured on the server. Set RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET (or razorpay.key_id / razorpay.key_secret).",
    );
  }

  if (!razorpayClient) {
    razorpayClient = new Razorpay({
      key_id: razorpayKeyId,
      key_secret: razorpayKeySecret,
    });
  }

  return razorpayClient;
}

function getRazorpayErrorMessage(error) {
  return error?.error?.description ||
    error?.description ||
    error?.message ||
    "Razorpay request failed";
}


async function requireOwnedShop(shopId, uid) {
  const normalizedShopId = String(shopId || '').trim();
  if (!normalizedShopId) {
    throw new functions.https.HttpsError('invalid-argument', 'shopId is required');
  }

  const shopDoc = await db.collection('shops').doc(normalizedShopId).get();
  if (!shopDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'Shop not found');
  }
  if (shopDoc.data().ownerId !== uid) {
    throw new functions.https.HttpsError(
        'permission-denied',
        'You can recharge only your own shop',
    );
  }
  return shopDoc;
}

async function fetchRechargePackage(packageId) {
  const packageDoc = await db.collection("packages").doc(packageId).get();

  if (!packageDoc.exists) {
    throw new functions.https.HttpsError("not-found", "Package not found");
  }

  const packageData = packageDoc.data() || {};
  const amount = Number(packageData.price || 0);

  if (!Number.isFinite(amount) || amount <= 0) {
    throw new functions.https.HttpsError(
        "failed-precondition",
        "Package price is invalid",
    );
  }

  return {packageData, amount};
}

/**
 * CREATE RAZORPAY CHECKOUT ORDER
 */
exports.createRazorpayOrder = functions
  .runWith({
    secrets: [
      "RAZORPAY_KEY_ID",
      "RAZORPAY_KEY_SECRET",
    ],
  })
  .https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Login required");
  }

  const {shopId, packageId} = data;
  if (!shopId || !packageId) {
    throw new functions.https.HttpsError(
        "invalid-argument",
        "shopId and packageId required",
    );
  }

  await requireOwnedShop(shopId, context.auth.uid);

  const razorpay = getRazorpayClient();
  const {packageData, amount} = await fetchRechargePackage(packageId);
  const rechargeRef = db.collection("recharges").doc();

  const order = await razorpay.orders.create({
    amount: Math.round(amount * 100),
    currency: "INR",
    receipt: rechargeRef.id,
    notes: {
      rechargeId: rechargeRef.id,
      shopId: String(shopId),
      packageId: String(packageId),
    },
  });

  await rechargeRef.set({
    shopId: shopId,
    ownerId: context.auth.uid,
    packageId: packageId,
    packageName: packageData.name,
    amount: amount,
    status: "pending",
    paymentStatus: "pending",
    activationStatus: "pending",
    paymentMethod: "razorpay_checkout",
    razorpayOrderId: order.id,
    createdAt: admin.firestore.Timestamp.now(),
  });

  return {
    orderId: order.id,
    rechargeId: rechargeRef.id,
    amount: order.amount,
    packageName: packageData.name,
    keyId: razorpayKeyId,
  };
});

/**
 * CREATE A SINGLE-USE, FIXED-AMOUNT UPI QR RECHARGE
 *
 * This path is intended for the case where the current phone has no UPI app.
 * The QR is scanned from a UPI app on another phone.
 */
exports.createRazorpayQrRecharge = functions
  .runWith({
    secrets: [
      "RAZORPAY_KEY_ID",
      "RAZORPAY_KEY_SECRET",
    ],
  })
  .https.onCall(async (data, context) => {
      if (!context.auth) {
        throw new functions.https.HttpsError(
            "unauthenticated",
            "Login required",
        );
      }

      const {shopId, packageId} = data;
      if (!shopId || !packageId) {
        throw new functions.https.HttpsError(
            "invalid-argument",
            "shopId and packageId required",
        );
      }

      await requireOwnedShop(shopId, context.auth.uid);

      const razorpay = getRazorpayClient();
      const {packageData, amount} = await fetchRechargePackage(packageId);
      const rechargeRef = db.collection("recharges").doc();
      const amountInPaise = Math.round(amount * 100);

      // Keep the QR short-lived. Razorpay returns the authoritative close_by.
      const requestedCloseBy = Math.floor(Date.now() / 1000) + (20 * 60);

      await rechargeRef.set({
        shopId: shopId,
        ownerId: context.auth.uid,
        packageId: packageId,
        packageName: packageData.name,
        amount: amount,
        status: "pending",
        paymentStatus: "pending",
        activationStatus: "pending",
        paymentMethod: "upi_qr",
        createdAt: admin.firestore.Timestamp.now(),
      });

      try {
        const qr = await razorpay.qrCode.create({
          type: "upi_qr",
          name: `Shop Recharge ${rechargeRef.id.slice(-8)}`,
          usage: "single_use",
          fixed_amount: true,
          payment_amount: amountInPaise,
          description: `Recharge: ${packageData.name || packageId}`,
          close_by: requestedCloseBy,
          notes: {
            rechargeId: rechargeRef.id,
            shopId: String(shopId),
            packageId: String(packageId),
            ownerId: String(context.auth.uid),
          },
        });

        await rechargeRef.update({
          razorpayQrCodeId: qr.id,
          qrImageUrl: qr.image_url,
          qrCloseBy: qr.close_by || requestedCloseBy,
          qrCreatedAt: admin.firestore.Timestamp.now(),
        });

        return {
          rechargeId: rechargeRef.id,
          qrCodeId: qr.id,
          qrImageUrl: qr.image_url,
          amount: amountInPaise,
          packageName: packageData.name,
          closeBy: qr.close_by || requestedCloseBy,
        };
      } catch (error) {
        const message = getRazorpayErrorMessage(error);

        await rechargeRef.set({
          status: "failed",
          paymentStatus: "not_started",
          qrCreationError: message,
          failedAt: admin.firestore.Timestamp.now(),
        }, {merge: true});

        console.error("Razorpay QR creation failed", message);
        throw new functions.https.HttpsError(
            "failed-precondition",
            `${message}. If QR Codes are not enabled for this Razorpay account, enable/request the QR Codes feature in Razorpay Dashboard/Support.`,
        );
      }
    }
);

/**
 * RAZORPAY WEBHOOK
 *
 * payment.captured handles normal Checkout orders.
 * qr_code.credited handles QR payments, which have order_id = null.
 */
exports.razorpayWebhook = functions
  .runWith({
    secrets: [
      "RAZORPAY_WEBHOOK_SECRET",
    ],
  })
  .https.onRequest(async (req, res) => {
  if (!razorpayWebhookSecret) {
    console.error("Razorpay webhook secret is not configured");
    return res.status(500).send("Webhook secret not configured");
  }

  const receivedSignature = req.headers["x-razorpay-signature"];
  if (typeof receivedSignature !== "string") {
    return res.status(400).send("Missing signature");
  }

  const digest = crypto
    .createHmac("sha256", razorpayWebhookSecret)
    .update(req.rawBody)
    .digest("hex");

  const signatureValid = digest.length === receivedSignature.length &&
    crypto.timingSafeEqual(
        Buffer.from(digest, "utf8"),
        Buffer.from(receivedSignature, "utf8"),
    );

  if (!signatureValid) {
    return res.status(400).send("Invalid signature");
  }

  try {
    const event = req.body.event;

    if (event === "payment.captured") {
      const payment = req.body?.payload?.payment?.entity;
      const orderId = payment?.order_id;

      // A QR payment has no order_id and is handled by qr_code.credited.
      if (!payment || !orderId) {
        return res.sendStatus(200);
      }

      const rechargeQuery = await db.collection("recharges")
          .where("razorpayOrderId", "==", orderId)
          .limit(1)
          .get();

      if (rechargeQuery.empty) {
        console.warn("No recharge found for Razorpay order", orderId);
        return res.sendStatus(200);
      }

      await processCapturedRecharge(
          rechargeQuery.docs[0],
          payment,
          "razorpay_checkout",
      );
      return res.sendStatus(200);
    }

    if (event === "qr_code.credited") {
      const payment = req.body?.payload?.payment?.entity;
      const qrCode = req.body?.payload?.qr_code?.entity;
      const qrCodeId = qrCode?.id;

      if (!payment || !qrCodeId) {
        console.warn("Invalid qr_code.credited payload");
        return res.sendStatus(200);
      }

      const rechargeQuery = await db.collection("recharges")
          .where("razorpayQrCodeId", "==", qrCodeId)
          .limit(1)
          .get();

      if (rechargeQuery.empty) {
        console.warn("No recharge found for Razorpay QR", qrCodeId);
        return res.sendStatus(200);
      }

      await processCapturedRecharge(
          rechargeQuery.docs[0],
          payment,
          "upi_qr",
      );
      return res.sendStatus(200);
    }

    return res.sendStatus(200);
  } catch (error) {
    console.error("Razorpay webhook processing failed", error);
    return res.status(500).send("Webhook processing failed");
  }
});

/**
 * Payment/recharge success and package activation are deliberately separate.
 *
 * 1. Captured payment => status=success / paymentStatus=captured.
 * 2. activatePackage transaction => activationStatus=activated.
 */
async function processCapturedRecharge(rechargeDoc, payment, paymentMethod) {
  const rechargeRef = rechargeDoc.ref;
  const rechargeData = rechargeDoc.data() || {};
  const expectedAmount = Math.round(Number(rechargeData.amount || 0) * 100);
  const paidAmount = Number(payment.amount || 0);

  if (payment.status !== "captured" || payment.captured !== true) {
    throw new Error(`Payment ${payment.id} is not captured`);
  }

  if (expectedAmount <= 0 || paidAmount !== expectedAmount) {
    await rechargeRef.set({
      paymentStatus: "amount_mismatch",
      activationStatus: "blocked",
      razorpayPaymentId: payment.id,
      receivedAmountPaise: paidAmount,
      expectedAmountPaise: expectedAmount,
      updatedAt: admin.firestore.Timestamp.now(),
    }, {merge: true});
    console.error(
        "Recharge payment amount mismatch",
        rechargeRef.id,
        expectedAmount,
        paidAmount,
    );
    return;
  }

  const latestSnap = await rechargeRef.get();
  const latest = latestSnap.data() || {};

  if (latest.paymentStatus !== "captured") {
    await rechargeRef.set({
      status: "success", // Recharge Successful (payment captured)
      paymentStatus: "captured",
      paymentMethod: paymentMethod,
      razorpayPaymentId: payment.id,
      paidAt: admin.firestore.Timestamp.now(),
      activationStatus: latest.activationStatus === "activated"
        ? "activated"
        : "processing",
      updatedAt: admin.firestore.Timestamp.now(),
    }, {merge: true});
  }

  try {
    await activatePackage(rechargeRef);
  } catch (error) {
    await rechargeRef.set({
      activationStatus: "failed",
      activationError: error.message || String(error),
      activationLastAttemptAt: admin.firestore.Timestamp.now(),
    }, {merge: true});
    throw error;
  }

  // This function is already idempotent using referralRewardProcessed and
  // deterministic ledger IDs, so it is safe on webhook retries.
  await walletSystem.processSecureReferralRewards(rechargeRef.id);
}

/**
 * ACTIVATE SHOP PACKAGE
 *
 * The recharge document is part of the same transaction as the shop update.
 * This prevents a duplicated webhook from extending/activating the package
 * twice. It also gives the UI an authoritative, separate Package Activated
 * state.
 *
 * @param {FirebaseFirestore.DocumentReference} rechargeRef Recharge document.
 * @return {Promise<boolean>} true when activation was applied in this call.
 */
async function activatePackage(rechargeRef) {
  return db.runTransaction(async (transaction) => {
    const rechargeDoc = await transaction.get(rechargeRef);
    if (!rechargeDoc.exists) throw new Error("Recharge not found");

    const rechargeData = rechargeDoc.data() || {};
    if (rechargeData.activationStatus === "activated") {
      return false;
    }

    if (
      rechargeData.status !== "success" ||
      rechargeData.paymentStatus !== "captured"
    ) {
      throw new Error("Recharge payment is not captured");
    }

    const {shopId, packageId} = rechargeData;
    const shopRef = db.collection("shops").doc(shopId);
    const packageRef = db.collection("packages").doc(packageId);

    const shopDoc = await transaction.get(shopRef);
    const packageDoc = await transaction.get(packageRef);

    if (!shopDoc.exists) throw new Error("Shop not found");
    if (!packageDoc.exists) throw new Error("Package not found");

    const packageData = packageDoc.data() || {};
    const durationDays = Number(packageData.durationDays || 0);
    if (durationDays <= 0) throw new Error("Invalid package duration");

    const rawLimits = packageData.limitations || {};
    const categoryLimits = {};
    Object.entries(rawLimits).forEach(([key, value]) => {
      categoryLimits[key] = Number.parseInt(String(value), 10) || 0;
    });

    const rawExclusives = packageData.exclusives || {};
    const exclusives = {};
    Object.entries(rawExclusives).forEach(([key, value]) => {
      const normalizedKey = key === "natinal" ? "national" : key;
      exclusives[normalizedKey] = Number.parseInt(String(value), 10) || 0;
    });

    const now = admin.firestore.Timestamp.now();
    const shopData = shopDoc.data() || {};
    if (!rechargeData.ownerId || shopData.ownerId !== rechargeData.ownerId) {
      throw new Error("Recharge owner does not own this shop");
    }
    //const oldExpiry = shopData.packageExpiryDate;

    // Preserve the project's current behavior: a recharge extends a still
    // active subscription instead of discarding remaining days.
   // const baseDate = oldExpiry && oldExpiry.toMillis() > now.toMillis()
   //   ? oldExpiry.toDate()
    //  : now.toDate();
   // const expiryDate = admin.firestore.Timestamp.fromDate(
    //    new Date(baseDate.getTime() + durationDays * 24 * 60 * 60 * 1000),
    // A successful recharge starts the selected package fresh from activation.
     // Remaining validity from the previous package is not carried forward.
    const expiryDate = admin.firestore.Timestamp.fromDate(
        new Date(now.toMillis() + durationDays * 24 * 60 * 60 * 1000),
    );

    transaction.update(shopRef, {
      activePackageId: packageId,
      activePackageName: packageData.name || packageId,
      packageName: packageData.name || packageId,
      packagePrice: Number(packageData.price || 0),
      price: Number(packageData.price || 0),
      packageOriginalPrice: Number(packageData.originalPrice || 0),
      durationDays: durationDays,
      totalProductLimit: categoryLimits.All || 0,
      exclusiveLimits: exclusives,
      packageRange: Number.parseInt(String(packageData.range || 0), 10) || 0,
      packageStartDate: now,
      packageExpiryDate: expiryDate,
      packageStatus: "active",
      packageUpdatedAt: now,
      updatedAt: now,
      categoryLimits: packageData.limitations || {},
      notificationUsage: 0,
      videoLimit: Math.max(0, Number(packageData.videoLimit || 0)),
      // Keep videoUsed across package changes; downgrades do not delete videos.
      videoUsed: Math.max(0, Number(shopData.videoUsed || 0)),
    });

    transaction.set(rechargeRef, {
      activationStatus: "activated", // Package Activated
      activatedAt: now,
      activationError: admin.firestore.FieldValue.delete(),
      updatedAt: now,
    }, {merge: true});

    console.log("Package activated for shop:", shopId, rechargeRef.id);
    return true;
  });
}

exports.assignCategoryToProduct =
  require("./variationSelection").assignCategoryToProduct;

exports.removeCategoryFromProduct =
  require("./variationSelection").removeCategoryFromProduct;

exports.deleteProduct =
  require("./variationSelection").deleteProduct;

exports.auditWallet = walletSystem.auditWallet;
//exports.createWithdrawRequest = walletSystem.createWithdrawRequest;
//exports.adminApproveWithdraw = walletSystem.adminApproveWithdraw;
//exports.adminRejectWithdraw = walletSystem.adminRejectWithdraw;
exports.updateWalletSettings = walletSystem.updateWalletSettings;
//exports.scanInvalidWalletCredits = walletSystem.scanInvalidWalletCredits;
//exports.cashfreePayoutWebhook = walletSystem.cashfreePayoutWebhook;
//exports.cashfreeRechargeWebhook = walletSystem.cashfreeRechargeWebhook;
//exports.verifyAndSavePayoutMethod = walletSystem.verifyAndSavePayoutMethod;


// Union withdrawal features
/*exports.createWithdrawRequest =
    unionSystem.createWithdrawRequest;

exports.adminApproveWithdraw =
    unionSystem.adminApproveBulkWithdraw;

exports.adminRejectWithdraw =
    unionSystem.adminRejectBulkWithdraw;

exports.adminGenerateUnionBulkFile =
    unionSystem.adminGenerateUnionBulkFile;

exports.adminImportUnionBankReply =
    unionSystem.adminImportUnionBankReply;

exports.savePayoutMethod = unionSystem.savePayoutMethod;*/


/*const unionSystem1 = require('./wallet_withdraw_union_bulk_patch');

exports.createWithdrawRequest = unionSystem1.createWithdrawRequest;
exports.savePayoutMethod = unionSystem1.savePayoutMethod;
exports.deletePayoutMethod = unionSystem1.deletePayoutMethod;
exports.setDefaultPayoutMethod = unionSystem1.setDefaultPayoutMethod;

exports.adminApproveWithdraw = unionSystem1.adminApproveBulkWithdraw;
exports.adminRejectWithdraw = unionSystem1.adminRejectBulkWithdraw;
exports.adminGenerateUnionBulkFile = unionSystem1.adminGenerateUnionBulkFile;
exports.adminImportUnionBankReply = unionSystem1.adminImportUnionBankReply;
exports.adminGetBeneficiarySummary = unionSystem1.adminGetBeneficiarySummary;
exports.adminMigrateLegacyPayoutMethods =
    unionSystem1.adminMigrateLegacyPayoutMethods;
exports.sendPushForUserNotification =
    unionSystem1.sendPushForUserNotification;*/

const unionSystem1 = require('./wallet_withdraw_union_bulk_patch');

exports.createWithdrawRequest =
    unionSystem1.createWithdrawRequest;

exports.savePayoutMethod =
    unionSystem1.savePayoutMethod;

exports.deletePayoutMethod =
    require('./union_bank_verification').deletePayoutMethod;

exports.setDefaultPayoutMethod =
    require('./union_bank_verification').setDefaultPayoutMethod;

exports.adminApproveWithdraw =
    unionSystem1.adminApproveBulkWithdraw;

exports.adminRejectWithdraw =
    unionSystem1.adminRejectBulkWithdraw;

exports.adminGenerateUnionBulkFile =
    unionSystem1.adminGenerateUnionBulkFile;

exports.adminImportUnionBankReply =
    unionSystem1.adminImportUnionBankReply;

// NEW
exports.adminMarkUnionBatchPaid =
    unionSystem1.adminMarkUnionBatchPaid;

exports.adminGetBeneficiarySummary =
    unionSystem1.adminGetBeneficiarySummary;

exports.adminMigrateLegacyPayoutMethods =
    unionSystem1.adminMigrateLegacyPayoutMethods;
exports.sendPushForUserNotification =
    unionSystem1.sendPushForUserNotification;





// Referral rewards are processed only from verified captured recharges
// through walletSystem.processSecureReferralRewards() in processCapturedRecharge.

// Trusted user-profile/referral APIs used by strict Firestore rules.
const accountProfile = require('./account_profile');
exports.followReferralShop = accountProfile.followReferralShop;
exports.validateReferralCode = accountProfile.validateReferralCode;
exports.createUserProfile = accountProfile.createUserProfile;
exports.applyReferral = accountProfile.applyReferral;
exports.getReferralNetwork = accountProfile.getReferralNetwork;
exports.cleanupMyLegacyPassword = accountProfile.cleanupMyLegacyPassword;

// Phase 10: protected discovery engagement counters.
const engagementMetrics = require('./engagement_metrics');
exports.updateProductEngagement = engagementMetrics.updateProductEngagement;


exports.sendShopFollowerNotification =
  require("./shop_follower_notifications").sendShopFollowerNotification;

// Web recharge/package updates -> inbox -> existing FCM delivery trigger.
const packageNotifications = require("./package_notifications");
exports.notifyRechargeStatus = packageNotifications.notifyRechargeStatus;
exports.notifyPackageExpiry = packageNotifications.notifyPackageExpiry;

// ShopFinders 20-second product video API (server-enforced package slots).
const productVideos = require('./product_videos');
// Enforce five free listings and paid quotas atomically on new product writes.
exports.createShopProduct = require("./shop_product_quota").createShopProduct;
exports.beginProductVideo = productVideos.beginProductVideo;
exports.completeProductVideo = productVideos.completeProductVideo;
exports.cancelProductVideo = productVideos.cancelProductVideo;
exports.removeProductVideo = productVideos.removeProductVideo;
exports.cleanupVideoForDeletedProduct = productVideos.cleanupVideoForDeletedProduct;
exports.expireProductVideoReservations = productVideos.expireProductVideoReservations;

// Public product previews (Open Graph, app links and install fallback).
exports.referralShopLanding = require("./referral_shop_landing").referralShopLanding;
exports.productShareLanding = require("./product_share_landing").productShareLanding;

// Monomart Union Bank manual ₹1 verification (admin calls; server-only bank data).
const unionVerification = require('./union_bank_verification');
exports.adminGenerateUnionVerificationBatch = unionVerification.adminGenerateUnionVerificationBatch;
exports.adminListUnionVerificationBatches = unionVerification.adminListUnionVerificationBatches;
exports.adminGetUnionVerificationBatch = unionVerification.adminGetUnionVerificationBatch;
exports.adminReconcileUnionVerificationBatch = unionVerification.adminReconcileUnionVerificationBatch;
exports.adminGetUnionVerificationTemplate = unionVerification.adminGetUnionVerificationTemplate;
exports.adminSetUnionVerificationTemplate = unionVerification.adminSetUnionVerificationTemplate;
exports.adminDownloadUnionVerificationBatch = unionVerification.adminDownloadUnionVerificationBatch;
exports.adminFindUnionVerificationFilesByAccountSuffix = unionVerification.adminFindUnionVerificationFilesByAccountSuffix;

exports.syncBrowserAnnouncementTopics=functions.https.onCall((data,ctx)=>require('./broadcast').web(admin,functions,data,ctx));
const media = require('./media');
exports.authorizePublicImage=functions.runWith(media.options||{}).https.onCall((data,ctx)=>media.image(db,functions,data,ctx));
const counters=require('./counters');
exports.getShopFollowerCount=functions.https.onCall((data,ctx)=>counters.followers(db,functions,data,ctx));
exports.syncUnreadCount=functions.runWith({failurePolicy:true}).firestore.document('users/{uid}/notifications/{id}')
  .onWrite((change,ctx)=>counters.changed(change)?counters.refresh(db,db.collection('users').doc(ctx.params.uid)):null);
