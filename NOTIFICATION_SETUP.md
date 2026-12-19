> For the shared MonoMart backend and current web rollout, follow [START_HERE.md](START_HERE.md) first.

# Admin-configured notification actions

This project includes the client, browser worker, iOS service extension and shared Firebase backend. The two uploaded user-project archives were byte-for-byte equivalent in file contents, so both delivered versions use the same implementation.

## What is implemented

- The admin can choose a body-tap destination and add zero to three buttons.
- Presets: Check, View, Read More, Remind Me Later, View Offer, Shop Now, Claim Now, Book Now, Track, Update Now, Pay Now, Custom. Every name can be edited (24-character limit).
- Each button either opens its own selected page or saves a reminder. Labels such as Pay Now or Claim Now are names for navigation; they do not perform payments or claims automatically.
- No Back, Cancel or Dismiss button is inserted.
- Destinations: Notifications, Home, Shop details (requires shop ID), Profile, My orders, Referral/rewards, Settings. Unsupported destinations fall back to Notifications. These are existing pages; this change does not create a new Offers page or allow arbitrary URLs.
- Reminder presets: next app visit, 1 hour, 3 hours, 24 hours, 3 days, 1 week. Optional daily repetition is bounded to 3, 7, 14 or 30 appearances.
- A system reminder action closes the notification and records the click without opening the app. The pending click is synchronized to the user's Firestore inbox when they next open the app. The delay starts at click time, including clicks made while the app is closed.
- Due reminders appear as tappable banners. Their CTA uses the first Open Page button, or the notification's body destination if no such button exists. Opening ends daily reminders. Inbox history remains available if the banner expires.
- Daily reminders are in-app banners when the app is available, not scheduled daily system pushes. A missed interval shows one reminder when the user returns, not a backlog of repeated banners. This package does not schedule campaign delivery or repeatedly broadcast campaigns.

## Install and deploy

1. Run `flutter pub get` in the admin and each client project. Lockfiles supplied by the uploads predate the new dependencies; pub get updates them. Run `flutter analyze` and your platform builds after dependency resolution.
2. Enable Firebase Authentication Email/Password. Create the admin account with an email/password and grant its UID the `admin: true` custom claim from a trusted Admin SDK environment. Sign in again after assigning the claim. The former simulated admin/admin login has been replaced. The callable checks the claim server-side; merely opening the admin UI does not grant sending permission.
3. Use the backend from ONE client project only. Both contain the same functions; deploy it once to `shopapp-cf253` (your existing Firebase project):
   ```sh
   cd functions
   npm ci
   npm test
   cd ..
   firebase deploy --only functions:sendAdminNotification,functions:listAdminNotificationCampaigns,functions:sendPushForUserNotification,firestore:rules
   ```
   Deployment was not performed here. Review the complete rules file in the context of any live changes before deploying it.
4. Build the admin with `flutter build web` and use your existing admin hosting configuration. The new composer is the Notifications sidebar entry.

## Browser notifications

- Get your public Web Push VAPID key in Firebase Console → Project Settings → Cloud Messaging → Web Push certificates.
- Build using your existing Maps/App Check setup and add:
  ```sh
  flutter build web --dart-define=FIREBASE_WEB_PUSH_VAPID_KEY=YOUR_PUBLIC_VAPID_KEY
  ```
- Host over HTTPS, including `firebase-messaging-sw.js`, `notification-store.js` and `notification-bridge.js`. Flutter copies the web directory into its web build.
- A signed-in user opens Notifications and presses the bell button to opt in. Permission is requested from that explicit gesture. No permission request is added at web startup.
- The service worker saves background action clicks in IndexedDB; Flutter persists them before deleting that worker event. Keep browser storage enabled. Browser/OS support determines how many action buttons are visible; all configured actions remain available in-app. Some browsers show none. On iPhone/iPad, test the installed home-screen PWA separately.
- The browser inbox is local until the website opens and synchronizes. A reminder clicked on one device while offline will not immediately appear on another device.

## Android

- Build and install with your normal Flutter Android workflow. The action receiver is already in AndroidManifest.xml.
- The admin backend sends high-priority data messages. The foreground/background Flutter handler renders one local notification with the configured buttons. This avoids an automatically displayed FCM notification without actions.
- OS restrictions, force-stopping the app, denied notification permission and device battery policies can prevent delivery. Test on actual target devices.

## iOS

- The NotificationService extension target is already included in Runner.xcodeproj and embedded by Runner. Do not create a second extension target.
- Run `flutter pub get`, then `pod install` in `ios`, and open `Runner.xcworkspace` in Xcode.
- Set the same signing team for Runner and NotificationService; provision the extension bundle ID `com.codenest.shopfinder.NotificationService` (adjust it if your actual Runner ID differs). Runner and the extension derive version/build values from Flutter's generated configuration.
- Confirm Runner has Push Notifications capability and the existing remote-notification background mode. Configure the APNs key/certificate in Firebase.
- APNs carries a visible alert and mutable-content flag. The extension registers the admin's names as native actions before delivery. AppDelegate records native action events durably and Dart acknowledges them only after processing. Local foreground actions use flutter_local_notifications and its background registrant.
- Background Remind Later has no foreground option, so it closes the notification without opening the app. Open Page actions bring the app forward; routing waits for the authenticated profile and splash flow.
- Build and test this integration on a physical iPhone. The source and Xcode object references were inspected, but no Xcode compilation, signing or iOS delivery test was possible in this environment.

## Verification and acceptance checks

29 Node tests passed: existing backend regressions, action validation/persistence, real push-trigger payload and 500-token splitting, worker remind/open/body clicks, and single-render data pushes. JavaScript syntax, new Xcode references, extension plist and Android XML were checked. Flutter analysis, Android/iOS builds, Firestore emulator rule tests and live push delivery were not run because their tooling/devices are unavailable here.

On each platform test foreground, background and cold-start states:

1. Admin sends Check → Shop details plus Remind Me Later → next visit.
2. Body tap opens the chosen body destination; Check opens the button destination.
3. Remind Me Later closes the system notification without opening the app.
4. Reopen the app: the banner appears; tapping it opens Shop details. History still contains the item.
5. Repeat with a future delay and a bounded daily repeat; no banner appears before its due time, and opening stops repeats.
6. Denied permission still leaves the in-app inbox usable. Invalid routes/buttons are rejected by the callable. Sign-out or a different account cannot consume another user's pending action.

## Main changed files

- `lib/app/data/services/notification_actions.dart`: shared routing, durable background events, reminder state, lifecycle and banners.
- `lib/app/data/services/push_notification_service.dart`: Android/local action rendering, callbacks and launch handling.
- `lib/app/data/services/notification_web_bridge*.dart`: conditional browser bridge.
- `lib/app/modules/customer/notification_screen/notification_screen.dart`: tappable items, actions, browser opt-in.
- `lib/main.dart`: shared action service initialization on mobile and web.
- `functions/index.js`: validated admin destination/button contract.
- `functions/wallet_withdraw_union_bulk_patch.js`: action data payload, Android/Web data messages and APNs alerts.
- `functions/test/*notification*.test.js`: backend and worker regression tests.
- `firestore.rules`, `firestore/notifications.rules.patch`: owner-only reminder/read-state updates.
- `web/index.html`, `web/notification-*.js`, `web/firebase-messaging-sw.js`: browser opt-in, display and durable action inbox.
- `android/app/src/main/AndroidManifest.xml`: action receiver.
- `ios/Runner/AppDelegate.swift`, `ios/NotificationService/*`, `ios/Runner.xcodeproj/project.pbxproj`: native actions, service extension and target embedding.

Technical references: https://pub.dev/packages/flutter_local_notifications/versions/19.5.0 and https://firebase.google.com/docs/cloud-messaging/web/receive-messages
