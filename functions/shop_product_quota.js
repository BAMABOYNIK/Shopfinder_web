"use strict";

const functions = require("firebase-functions");
const admin = require("firebase-admin");
const {getEffectiveProductQuota, isListedProduct} =
  require("./product_quota_policy");

const db = admin.firestore();
const reject = (code, message) => {
  throw new functions.https.HttpsError(code, message);
};
const isObject = (value) => value && typeof value === "object" &&
  !Array.isArray(value);
const text = (value, maxLength = 4000) => typeof value === "string" &&
  value.length <= maxLength ? value.trim() : "";

function sanitizeProduct(input) {
  if (!isObject(input)) reject("invalid-argument", "Invalid product.");
  const productId = text(input.productId, 128);
  const shopId = text(input.shopId, 128);
  const productName = text(input.productName, 200);
  if (!productId || productId.includes("/") ||
      !shopId || shopId.includes("/") || !productName) {
    reject("invalid-argument", "Product ID, shop ID and name are required.");
  }

  const general = input.generalAttributes;
  const specific = input.categorySpecificAttributes;
  const generalKeys = ["brand", "weight", "unit", "description",
    "expiryDate", "mrp", "sellingPrice", "inStock"];
  if (!isObject(general) || !Object.keys(general).every((k) => generalKeys.includes(k)) ||
      !isObject(specific) ||
      JSON.stringify(specific).length > 40000) {
    reject("invalid-argument", "Invalid product attributes.");
  }
  const images = input.galleryImages == null ? [] : input.galleryImages;
  if (!Array.isArray(images) || images.length > 4 ||
      !images.every((url) => !!text(url, 4096))) {
    reject("invalid-argument", "Invalid product gallery.");
  }
  const mainImage = text(input.mainImage, 4096);
  if (!mainImage) reject("invalid-argument", "Product image required.");

  const collectionFields = ["collectionId", "subCollectionId", "thirdCollectionId"];
  const product = {
    productId, shopId, productName,
    categoryId: input.categoryId == null ? null : text(input.categoryId, 128),
    generalAttributes: general,
    categorySpecificAttributes: specific,
    mainImage,
    galleryImages: images,
    isSpecialItem: input.isSpecialItem === true,
    categories: [], // Paid discovery placements must be assigned server-side.
    is_deleted: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
  for (const key of collectionFields) {
    product[key] = input[key] == null ? null : text(input[key], 128);
  }
  return product;
}

/**
 * All new listings go through this transaction. The same shop doc is updated
 * for every insertion; concurrent attempts therefore conflict/retry and cannot
 * both consume the last free slot. Direct client product creation is denied by
 * Firestore rules. Existing deleted listings do not consume a slot.
 */
exports.createShopProduct = functions.https.onCall(async (data, context) => {
  if (!context.auth) reject("unauthenticated", "Please sign in first.");
  const product = sanitizeProduct(data && data.product);
  const shopRef = db.collection("shops").doc(product.shopId);
  const productRef = db.collection("products").doc(product.productId);

  return db.runTransaction(async (transaction) => {
    const shopDoc = await transaction.get(shopRef);
    if (!shopDoc.exists || shopDoc.get("ownerId") !== context.auth.uid) {
      reject("permission-denied", "You are not the owner of this shop.");
    }
    const existing = await transaction.get(productRef);
    if (existing.exists) reject("already-exists", "This product already exists.");

    // Count current products in the transaction, not an untrusted client count.
    const productDocs = await transaction.get(
        db.collection("products").where("shopId", "==", product.shopId));
    const used = productDocs.docs.filter((doc) => isListedProduct(doc.data())).length;
    const quota = getEffectiveProductQuota(shopDoc.data());
    if (used >= quota.limit) {
      reject("resource-exhausted", quota.hasPaidPlan ?
        `Your plan allows ${quota.limit} products. Recharge to add more.` :
        `You have used all 5 free product slots. Recharge to add more.`);
    }

    transaction.create(productRef, product);
    // A common write target makes simultaneous requests for the final slot
    // serialize even when the products query initially returns the same count.
    transaction.update(shopRef, {
      productQuotaRevision: admin.firestore.FieldValue.increment(1),
    });
    return {productId: product.productId, used: used + 1, limit: quota.limit};
  });
});
