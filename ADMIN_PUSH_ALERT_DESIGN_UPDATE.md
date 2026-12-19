# Admin push alerts: blue action buttons and expanded text

The admin sender in `Shopfinder_Admin-main` can now select a destination and add 1–3 action buttons. By default, an admin announcement has **View** (opens Notifications) and **Remind Me Later** (next app visit). An older admin console that sends no button configuration receives the same defaults from `functions/index.js`. Existing custom buttons are preserved.

## How the user sees it

- The Firestore `users/{uid}/notifications/{notificationId}` create event still triggers `sendPushForUserNotification`: no duplicate push is sent by the admin callable.
- Android receives the high-priority data push and shows one local heads-up-capable notification with the configured action buttons. All action titles use blue `#1565C0` via `AndroidNotificationAction.titleColor`. A BigText-style expanded notification shows longer title/body content; no fixed height is imposed.
- The in-app Notifications list uses blue action buttons that wrap to the next line and grow the card instead of overflowing on small devices.
- iOS and Web preserve their existing action handling. Their notification color, width, collapsed height and visible action count are chosen by the OS/browser. Android skins can also override the suggested action color. App code cannot make every system alert match the reference screenshot pixel-for-pixel.
- Remind Me Later saves a due reminder and dismisses the system alert. Delayed/daily reminders appear inside the app when due, not as scheduled daily OS pushes.
- Device notification permission, registered FCM tokens, battery settings, and platform rules still determine whether a heads-up alert is actually delivered/displayed. Messages are stored in the recipient's app inbox regardless.

## Deploy

1. Use the **customer project** backend only: `cd functions && npm ci && npm test && cd ..`.
2. Deploy (from this project) `firebase deploy --only functions:sendAdminNotification,functions:sendPushForUserNotification` and ensure associated Firestore rules are deployed according to `NOTIFICATION_SETUP.md`.
3. In both admin and customer Flutter projects run `flutter pub get` and `flutter analyze`, then build and install/host your respective clients.
4. On Android, allow notifications (Android 13+), log in, and send a real campaign from Admin Notifications. Test foreground/background/cold-start, expanded and collapsed alerts, View, Remind Later and long messages. Test iOS and web separately.

`node --test functions/test/*.test.js` completed with 30 passing Node tests in this delivery. Flutter/physical device builds and Firebase deployment were **not** performed in this environment.
