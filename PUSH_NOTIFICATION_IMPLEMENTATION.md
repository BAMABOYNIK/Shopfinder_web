# ShopFinder mobile push notifications

## Included
- FCM token registration on login and token refresh.
- Token removal when the same device signs out or changes user.
- Android 13+ notification permission.
- High-priority Android notification channel.
- Foreground notifications through flutter_local_notifications.
- Background/closed-app notifications through Firebase Cloud Messaging.
- Notification tap opens the in-app Notifications page.
- Firestore onCreate trigger sends push only after the in-app notification is committed.
- Invalid FCM tokens are removed automatically.

## Run/deploy
1. Run `flutter pub get`.
2. Rebuild and install the mobile app so the device registers its FCM token.
3. Merge `firestore/notifications.rules.patch` into the active Firestore rules and deploy them.
4. Deploy functions: `firebase deploy --only functions:sendPushForUserNotification`.
5. Deploy your payout functions if they are not deployed yet.
6. Log in on a real Android/iOS device and allow notifications.
7. Complete a new payout. Existing notification documents do not retrigger an onCreate function.

## Important
- Android push works with the existing google-services.json configuration.
- For iOS, enable Push Notifications and Background Modes > Remote notifications in Xcode, then upload an APNs authentication key in Firebase Console.
- Test on a physical phone. Delivery behavior on emulators can differ.
