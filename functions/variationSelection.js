/*
const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

exports.assignCategoryToProduct = functions.https.onCall(
    async (data, context) => {
      try {
        const {shopId, productId, categoryName} = data;

        if (!shopId || !productId || !categoryName) {
          throw new functions.https.HttpsError(
              "invalid-argument",
              "Missing required fields",
          );
        }

        const shopRef = db.collection("shops").doc(shopId);
        const productRef = db.collection("products").doc(productId);

        return await db.runTransaction(async (transaction) => {
          const shopDoc = await transaction.get(shopRef);
          if (!shopDoc.exists) {
            throw new functions.https.HttpsError(
                "not-found",
                "Shop not found",
            );
          }

          const shop = shopDoc.data();

          // 1️⃣ Check package active
          if (shop.packageStatus !== "active") {
            throw new functions.https.HttpsError(
                "failed-precondition",
                "No active package",
            );
          }

          // 2️⃣ Check expiry
          const now = admin.firestore.Timestamp.now();
          if (shop.packageExpiryDate.toDate() < now.toDate()) {
            throw new functions.https.HttpsError(
                "failed-precondition",
                "Package expired",
            );
          }

          // 3️⃣ Get package details
          const packageDoc = await transaction.get(
              db.collection("packages").doc(shop.activePackageId),
          );

          if (!packageDoc.exists) {
            throw new functions.https.HttpsError(
                "not-found",
                "Package not found",
            );
          }

          const packageData = packageDoc.data();
          const limit = packageData.limitations[categoryName];

          if (limit === undefined) {
            throw new functions.https.HttpsError(
                "invalid-argument",
                "Invalid category",
            );
          }

          // 4️⃣ Count current usage
          const productsSnap = await db
              .collection("products")
              .where("shopId", "==", shopId)
              .where("categories", "array-contains", categoryName)
              .get();

          const currentCount = productsSnap.size;

          if (currentCount >= limit) {
            throw new functions.https.HttpsError(
                "resource-exhausted",
                `Limit reached for ${categoryName}`,
            );
          }

          // 5️⃣ Get product
          const productDoc = await transaction.get(productRef);
          if (!productDoc.exists) {
            throw new functions.https.HttpsError(
                "not-found",
                "Product not found",
            );
          }

          const product = productDoc.data();
          const categories = product.categories || [];

          // Prevent duplicate
          if (categories.includes(categoryName)) {
            throw new functions.https.HttpsError(
                "already-exists",
                "Category already assigned",
            );
          }

          // 6️⃣ Update product
          transaction.update(productRef, {
            categories: admin.firestore.FieldValue.arrayUnion(categoryName),
            updatedAt: admin.firestore.Timestamp.now(),
          });

          return {
            success: true,
            message: "Category assigned successfully",
          };
        });
      } catch (error) {
        console.error(error);
        throw error;
      }
    },
);*/

const functions = require("firebase-functions");
const admin = require("firebase-admin");

const db = admin.firestore();

const ALLOWED_DISCOVERY_CATEGORIES = new Set([
  "newInArea",
  "recommended",
  "trending",
  "premium",
]);

function requireAuthenticatedShopOwner(context, shop) {
  if (!context.auth) {
    throw new functions.https.HttpsError(
        "unauthenticated",
        "Login required",
    );
  }

  if (shop.ownerId !== context.auth.uid) {
    throw new functions.https.HttpsError(
        "permission-denied",
        "You do not own this shop",
    );
  }
}

function validateDiscoveryCategory(categoryName) {
  if (!ALLOWED_DISCOVERY_CATEGORIES.has(categoryName)) {
    throw new functions.https.HttpsError(
        "invalid-argument",
        "Invalid discovery category",
    );
  }
}

exports.assignCategoryToProduct = functions.https.onCall(
    async (data, context) => {
      const {shopId, productId, categoryName} = data;

      if (!shopId || !productId || !categoryName) {
        throw new functions.https.HttpsError(
            "invalid-argument",
            "Missing required fields",
        );
      }

      validateDiscoveryCategory(categoryName);

      const shopRef = db.collection("shops").doc(shopId);
      const productRef = db.collection("products").doc(productId);

      return db.runTransaction(async (transaction) => {
        const shopDoc = await transaction.get(shopRef);
        const productDoc = await transaction.get(productRef);

        if (!shopDoc.exists || !productDoc.exists) {
          throw new functions.https.HttpsError("not-found", "Data missing");
        }

        const shop = shopDoc.data();
        const product = productDoc.data();

        requireAuthenticatedShopOwner(context, shop);

        if (product.shopId !== shopId) {
          throw new functions.https.HttpsError(
              "permission-denied",
              "Product does not belong to this shop",
          );
        }

        // ✅ Check package active
        if (shop.packageStatus !== "active") {
          throw new functions.https.HttpsError(
              "failed-precondition",
              "Package inactive",
          );
        }

        // ✅ Get usage + limit (NO PACKAGE READ)
        // const used = shop.categoryUsage?.[categoryName] || 0;
        // const limit = shop.categoryLimits?.[categoryName] || 0;

        const used =
       shop.categoryUsage && shop.categoryUsage[categoryName] ?
         shop.categoryUsage[categoryName] :
         0;

        const limit =
       shop.categoryLimits && shop.categoryLimits[categoryName] ?
         shop.categoryLimits[categoryName] :
         0;

        if (limit === 0) {
          throw new functions.https.HttpsError(
              "invalid-argument",
              "Invalid category",
          );
        }

        if (used >= limit) {
          throw new functions.https.HttpsError(
              "resource-exhausted",
              `Limit reached for ${categoryName}`,
          );
        }

        // if (product.categories?.includes(categoryName)) {
        if ((product.categories || []).includes(categoryName)) {
          throw new functions.https.HttpsError(
              "already-exists",
              "Already assigned",
          );
        }

        // ✅ Update product
        transaction.update(productRef, {
          categories: admin.firestore.FieldValue.arrayUnion(categoryName),
          updatedAt: admin.firestore.Timestamp.now(),
        });

        // ✅ Increment usage
        transaction.update(shopRef, {
          [`categoryUsage.${categoryName}`]:
          admin.firestore.FieldValue.increment(1),
        });

        return {
          success: true,
          message: "Category assigned",
        };
      });
    },
);


exports.removeCategoryFromProduct = functions.https.onCall(
    async (data, context) => {
      const {shopId, productId, categoryName} = data;

      if (!shopId || !productId || !categoryName) {
        throw new functions.https.HttpsError(
            "invalid-argument",
            "Missing required fields",
        );
      }

      validateDiscoveryCategory(categoryName);

      const shopRef = db.collection("shops").doc(shopId);
      const productRef = db.collection("products").doc(productId);

      return db.runTransaction(async (transaction) => {
        const shopDoc = await transaction.get(shopRef);
        const productDoc = await transaction.get(productRef);

        if (!shopDoc.exists || !productDoc.exists) {
          throw new functions.https.HttpsError("not-found", "Data missing");
        }

        const shop = shopDoc.data();
        const product = productDoc.data();

        requireAuthenticatedShopOwner(context, shop);

        if (product.shopId !== shopId) {
          throw new functions.https.HttpsError(
              "permission-denied",
              "Product does not belong to this shop",
          );
        }

        // if (!product.categories?.includes(categoryName)) {
        if (!(product.categories || []).includes(categoryName)) {
          throw new functions.https.HttpsError(
              "failed-precondition",
              "Category not found",
          );
        }

        // ✅ Remove category
        transaction.update(productRef, {
          categories: admin.firestore.FieldValue.arrayRemove(categoryName),
          updatedAt: admin.firestore.Timestamp.now(),
        });

        // ✅ Decrement usage
        transaction.update(shopRef, {
          [`categoryUsage.${categoryName}`]:
          admin.firestore.FieldValue.increment(-1),
        });

        return {success: true};
      });
    },
);


exports.deleteProduct = functions.https.onCall(
    async (data, context) => {
      const shopId = String(data?.shopId || "").trim();
      const productId = String(data?.productId || "").trim();
      if (!shopId || !productId) {
        throw new functions.https.HttpsError(
            "invalid-argument",
            "shopId and productId are required",
        );
      }

      const shopRef = db.collection("shops").doc(shopId);
      const productRef = db.collection("products").doc(productId);

      return db.runTransaction(async (transaction) => {
        const shopDoc = await transaction.get(shopRef);
        const productDoc = await transaction.get(productRef);

        if (!shopDoc.exists || !productDoc.exists) {
          throw new functions.https.HttpsError("not-found", "Data missing");
        }

        const shop = shopDoc.data();
        const product = productDoc.data();
        requireAuthenticatedShopOwner(context, shop);

        if (product.shopId !== shopId) {
          throw new functions.https.HttpsError(
              "permission-denied",
              "Product does not belong to this shop",
          );
        }

        if (product.is_deleted === true) {
          return {success: true, alreadyDeleted: true};
        }

        const categories = (product.categories || []).filter(
            (cat) => ALLOWED_DISCOVERY_CATEGORIES.has(cat),
        );
        const usage = shop.categoryUsage || {};
        const updates = {};
        categories.forEach((cat) => {
          if (Number(usage[cat] || 0) > 0) {
            updates[`categoryUsage.${cat}`] =
              admin.firestore.FieldValue.increment(-1);
          }
        });

        if (Object.keys(updates).length > 0) {
          updates.updatedAt = admin.firestore.Timestamp.now();
          transaction.update(shopRef, updates);
        }

        transaction.update(productRef, {
          is_deleted: true,
          categories: [],
          updatedAt: admin.firestore.Timestamp.now(),
        });

        return {success: true};
      });
    },
);
