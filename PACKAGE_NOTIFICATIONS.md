# Recharge and package notifications

The Play app stays read-only for recharge. Purchases continue on the independent website. Backend state changes create inbox notifications under users/{ownerId}/notifications, and the existing sendPushForUserNotification function sends the mobile push.

## Events

- Recharge successful: server records both status=success and paymentStatus=captured.
- Package activated: captured recharge has activationStatus=activated.
- Activation needs attention: captured recharge has activationStatus=failed or blocked. Message says payment was received and not to pay again.
- Recharge review: paymentStatus=amount_mismatch.
- Recharge unsuccessful: backend records status=failed or paymentStatus=failed. This observer does not add payment.failed webhook handling or detect browser cancellation.
- Package expires soon: active package expires within 3 days.
- Package expired: active package expiry timestamp has passed.

The daily expiry check runs at 09:00 Asia/Kolkata. It does not change entitlement state. It scans shops in pages of 200, with one notice per expiry/type. For very large shop collections, partition this job before its 540-second timeout is reached.

Recharge recipient must match the current shop owner. Notifications and separate deduplication receipts are committed transactionally, so webhook retries and later state changes do not recreate the same inbox event, even after the user deletes it. Current recharge data is re-read to avoid processing stale state. Push transport uses the existing FCM trigger; exactly-once device delivery is not guaranteed by this implementation.

## Deploy

From the ShopFinder project root, using your Firebase CLI/account:

```powershell
firebase deploy --only functions:notifyRechargeStatus,functions:notifyPackageExpiry,functions:sendPushForUserNotification
```

Confirm the intended Firebase project before deployment (the archive's current default is shopapp-cf253). The scheduled function requires a billing-enabled Firebase project and Cloud Scheduler. Existing notifications do not require a new Flutter screen or a payment flow. The new functions do not run until deployed.

This is a forward-looking observer, not a historical recharge backfill. An existing recharge can produce a notice if its document changes after deployment. The expiry job also notices already-expired shops still marked active.

## Validate on a device

1. Log into the app once and allow notifications so the existing service registers its FCM token.
2. Complete an authorized/test recharge through the website.
3. Confirm captured payment and activation state in Firestore. Two separate inbox messages should appear: Recharge successful and Package activated.
4. Confirm push with the app foregrounded and backgrounded. Push requires notification permission, a valid stored FCM token, network connectivity and the deployed push function. The inbox remains available even if push cannot be delivered.
5. Replay the same verified webhook in a test environment: no extra inbox messages should be created.
6. Test activation failure and recovery, and packages near/past expiry in a test environment.

## Verification completed

22 Node backend tests pass, including trigger integration with fake Firestore, ownership, unconfirmed payments, capture/activation separation, failure wording, expiry boundaries, duplicate events and deletion-safe receipts. JavaScript syntax checks pass. Tests use mocks; no live payment, FCM delivery, emulator or production deployment was performed. Flutter SDK is unavailable here. The earlier unrelated Product Details lifecycle audit issue remains unchanged.
