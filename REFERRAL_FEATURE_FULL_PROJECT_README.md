# ShopFinder Web — Complete project with referral QR card feature

This archive is the **complete Flutter Web application source project** based on
`ShopFinders-shopfinder_web` from the provided web-project ZIP, with the referral
card changes already integrated. You **do not need to apply a patch** or merge
source files.

## Referral card features

- Brand-blue card (`#0573FA`) with a 7px white outer border.
- White `ShopFinder` branding and referral code text.
- If the account has no shop, the user's name appears under the brand.
- If the account has a shop, `Welcome to,` and the actual shop name appear.
- The QR encodes the existing registration/referral URL in a white QR panel.
- **Download QR Card** saves the entire visible card (including white border)
  as a **high-quality `.jpg` / JPEG** through the browser's Downloads feature.
- Other referral actions (copy code, copy link, referral history) remain in place.
- No placeholder referral code is used while account data is missing.

## Open and run

1. Extract the ZIP and open the **ShopFinder_Web_Complete** folder in your IDE.
2. With Flutter SDK installed, open a terminal in that folder and run:

   ```bash
   flutter pub get
   flutter run -d chrome
   ```

3. Sign in with an account, navigate to **Referral Services → Referrals**,
   and check the preview and the **Download QR Card** button.
4. For release validation, run:

   ```bash
   flutter test test/referral_download_card_test.dart
   flutter build web
   ```

The original `pubspec.lock` is included for reference to the application's
existing dependencies; `flutter pub get` updates it to include the newly
introduced `image` package and direct `web` dependency. Firebase/Web configuration
is inherited from your uploaded project. Check environment and deployment
settings before publishing.

## Main files involved

- `lib/app/modules/customer/referral_services_screen/referral_services_screen.dart`
- `lib/app/modules/customer/referral_services_screen/referral_services_controller.dart`
- `lib/app/modules/customer/referral_services_screen/referral_download_card.dart`
- `lib/app/modules/customer/referral_services_screen/referral_card_jpeg.dart`
- `lib/app/modules/customer/referral_services_screen/referral_card_browser_download_web.dart`
- `lib/app/modules/customer/referral_services_screen/referral_card_browser_download_stub.dart`
- `pubspec.yaml`
- `test/referral_download_card_test.dart`

The source project includes `lib/`, `web/`, `assets/`, Firebase-related config,
server functions, tests, docs and its other project files. Generated `.dart_tool/`,
`build/`, `.firebase/`, and IDE/Git caches are excluded; Flutter recreates build
outputs after `flutter pub get` and `flutter build web`.

## Verification status

The previously prepared integration patch was applied and successfully passed
reverse-apply verification against the source. The complete project's modified
files were checked for presence. This environment does **not** have a Flutter
SDK, so compilation, widget tests, and real browser downloads were **not run**.
