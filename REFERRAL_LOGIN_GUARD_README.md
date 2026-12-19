# Referral link login guard

Referral URLs such as `https://shopapp-cf253.web.app/register?ref=ABCDEFGH`
should only open registration for **signed-out** users.

- **App running, signed in:** show **Already logged in** on the current screen,
  with no navigation to registration.
- **Cold launch, signed in:** splash waits for Firebase authentication to be
  restored, loads the existing user/dashboard, then displays the message.
- **Signed out:** open registration with the referral code.
- **After successful sign-in:** discard any obsolete saved referral code.

## What changed

- `lib/app/data/services/product_deep_link_service.dart`: check active Firebase
  login before referral navigation, including a second check before opening
  registration; keep the existing single `app_links` listener and product links.
- `lib/app/modules/splash_screen/splash_controller.dart`: wait for Firebase Auth
  restore and process referral links only after checking the session.
- `lib/app/modules/refferel_system/referrel_service.dart`: snackbar message.
- `lib/app/modules/auth/login_screen/login_screen_controller.dart`: remove an
  obsolete stored referral after a successful regular or Google login.
- `lib/main.dart`: remove unused duplicate-listener reference.

The existing Android manifest already has `flutter_deeplinking_enabled=false`,
so **no AndroidManifest changes** are required.

## Manual smoke tests

1. Log in, keep app open, click a valid referral link. Check current screen
   remains and `Already logged in` appears.
2. Log out, click the same link. Verify registration opens with the code.
3. Log in, terminate the app process (do not log out), click a referral link.
   Verify the regular dashboard opens and the message appears.
4. Open a referral while logged out, then log in via the login screen. Relaunch
   normally and verify no old referral-registration redirect occurs.
5. Open a product-sharing link and verify its existing behavior is unchanged.

Flutter/Dart SDK tools were not available in the editing environment, so run
`flutter analyze` and the above on-device tests after extracting this project.
