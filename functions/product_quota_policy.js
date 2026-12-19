"use strict";

const FREE_PRODUCT_LIMIT = 5;

/**
 * Select the maximum number of CURRENT (not lifetime) product listings.
 * Server-owned package fields are trusted only after a captured recharge.
 * An absent/expired/inactive/malformed package never grants unlimited slots.
 * @param {object} shop Firestore shops/{shopId} document data.
 * @param {number} nowMillis Current epoch millis, injectable for tests.
 * @return {{limit: number, hasPaidPlan: boolean}}
 */
function getEffectiveProductQuota(shop, nowMillis = Date.now()) {
  const rawLimits = shop.categoryLimits || {};
  const rawLimit = rawLimits.All == null ? shop.totalProductLimit : rawLimits.All;
  const planLimit = Number(rawLimit);
  const expiry = shop.packageExpiryDate;
  const expiresMillis = expiry && typeof expiry.toMillis === "function" ?
    expiry.toMillis() : (expiry instanceof Date ? expiry.getTime() : 0);
  const paid = String(shop.packageStatus || "").toLowerCase() === "active" &&
    typeof shop.activePackageId === "string" &&
    shop.activePackageId.trim().length > 0 &&
    expiresMillis > nowMillis &&
    Number.isSafeInteger(planLimit) && planLimit > 0;

  return {limit: paid ? planLimit : FREE_PRODUCT_LIMIT, hasPaidPlan: paid};
}

function isListedProduct(product) {
  return product.is_deleted !== true && product.isDeleted !== true;
}

module.exports = {FREE_PRODUCT_LIMIT, getEffectiveProductQuota, isListedProduct};
