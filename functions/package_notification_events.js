"use strict";

const DAY = 24 * 60 * 60 * 1000;

function rechargeEvents(recharge, packageName = "your package") {
  const events = [];
  const captured = recharge.status === "success" && recharge.paymentStatus === "captured";
  if (captured) {
    events.push({
      type: "recharge_success", title: "Recharge successful",
      message: `Your payment of ₹${Number(recharge.amount || 0)} for ${packageName} has been received.`,
    });
    if (recharge.activationStatus === "activated") {
      events.push({type: "package_activated", title: "Package activated",
        message: `${packageName} is now active. You can view its details in Active Plan.`});
    } else if (recharge.activationStatus === "failed" || recharge.activationStatus === "blocked") {
      events.push({type: "package_activation_failed", title: "Package activation needs attention",
        message: `Your payment was received, but ${packageName} could not be activated. Do not pay again. Please contact support.`});
    }
  } else if (recharge.paymentStatus === "amount_mismatch") {
    events.push({type: "recharge_review", title: "Recharge needs review",
      message: "The received payment amount does not match this recharge. Please contact support before paying again."});
  } else if (recharge.status === "failed" || recharge.paymentStatus === "failed") {
    events.push({type: "recharge_failed", title: "Recharge unsuccessful",
      message: "This recharge was not completed. Check your payment status before trying again."});
  }
  return events;
}

function expiryEvent(shop, nowMillis) {
  const expiry = shop.packageExpiryDate;
  if (shop.packageStatus !== "active" || !expiry || typeof expiry.toMillis !== "function") return null;
  const expiryMillis = expiry.toMillis();
  if (!Number.isFinite(expiryMillis)) return null;
  const name = shop.activePackageName || shop.packageName || "Your package";
  if (expiryMillis <= nowMillis) {
    return {type: "package_expired", title: "Package expired",
      message: `${name} has expired. View your package status in Active Plan.`, expiryMillis};
  }
  if (expiryMillis - nowMillis <= 3 * DAY) {
    return {type: "package_expiring", title: "Package expires soon",
      message: `${name} expires within 3 days. View your package details in Active Plan.`, expiryMillis};
  }
  return null;
}

// Read-before-create protects isRead and prevents another onCreate push on retries.
async function createOnce(transaction, ref, value, receiptRef = ref) {
  const snapshot = await transaction.get(receiptRef);
  if (snapshot.exists) return false;
  if (receiptRef !== ref) transaction.create(receiptRef, {notificationId: ref.id});
  transaction.create(ref, value);
  return true;
}

module.exports = {rechargeEvents, expiryEvent, createOnce};
