# User payout notification system

## Added
- Firestore notification creation when a Union Bank payout is marked completed.
- Duplicate-safe document ID: `payout_completed_<redeemRequestDocumentId>`.
- Customer notification screen with newest-first ordering.
- Unread badge on the customer dashboard bell.
- Mark one notification read and mark all notifications read.
- Date/time, amount, transaction ID and redeem references saved with each notification.

## Firestore path
`users/{userUid}/notifications/{notificationId}`

## Deploy
1. Merge the notification rules from `firestore/notifications.rules.patch` into the active Firestore rules file and deploy rules.
2. Deploy Cloud Functions: `firebase deploy --only functions`.
3. Run the Flutter app. No new pub dependency is required; `cloud_firestore`, `firebase_auth`, and `intl` already exist.

## Important
This is an in-app notification system. It appears in the app when the user opens it. Device push notifications while the app is closed require Firebase Cloud Messaging and device-token registration as an additional feature.
