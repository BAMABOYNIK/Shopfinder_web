# ShopFinder — 25 October 2026 app → web synchronization

## Inputs

- Source of app changes: `ShopFinders-new-play-app` (first uploaded ZIP).
- Target: `ShopFinder_Web_Updated` (second uploaded ZIP, which already contained the 24 October app→web feature integration).
- Output: this **Flutter Web source project**. No Firebase deployment was performed.

## Changes applied to the web project

1. **Shop detail product tiles:** Ported the app's new `customerShopDetailProductCard` widget and wired it into both horizontal discovery strips and the shop product grid. The updated compact cards show the product photo, video preview, wishlist control, optional discovery badge, product name and selling price in separate panels.
2. **Customer product detail:** Synced the app's updated pricing display so strikethrough MRP and percent discount are hidden when the selling price is the same. Synced its share-button layout. Excluded wishlist/analytics counters from editable/displayed attribute maps.
3. **Notifications:** Synced the app's compact notification presentation: title styling, date/time positions, read/unread borders, spacing, message text, and small action buttons. Preserved the web browser notification-enabling action.
4. **Shop dashboard:** Synced the latest app's three-dot menu treatment. Preserved the browser-specific activation reminder session guard and all existing shop/product/collection navigation.
5. **Referral link handling:** Ported the app's duplicate-link guard to avoid repeated registration-navigation state from the same referral URL.
6. **Recharge Plans:** **Exception requested by the user:** the display text **`Shopfinder.web.app` is a tappable underlined link**, opening `https://shopfinder.web.app/` in a new browser tab; the copy-address button also copies that URL. The original app ZIP contained plain, non-tappable text; we intentionally did not copy that behavior.
7. **Supporting docs/configuration:** Brought over the product-sharing implementation notes, app-link association example, and the updated product-quota rules comments. Existing web hosting/PWA branding, maps setup, referral-card JPEG browser downloads, link routing and other web integrations were kept intact.
8. **Regression coverage:** Expanded `tool/validate_web_merge.py` to check the ported shop tile, notification design, product-attribute sanitization, and clickable recharge URL.

## App changes already present in the web baseline

The web ZIP already included major app features: five free product slots and transactional quota enforcement, active-recharge customer visibility, shop subscriptions, collection/navigation flows, referral and registration logic, product sharing and deep linking, product video upload/playback, map/geocoding, notifications, analytics, and associated Cloud Functions and rules. These implementations were **retained**, not overwritten with potentially incompatible Android/iOS code.

## Web-specific adaptations intentionally kept

- Firebase Google sign-in **browser popup** instead of native Google Sign-In widget flow.
- `XFile` / `putData` browser upload support, browser video controller and previews, geolocation permission workarounds, browser geocoding, and crop helpers rather than native `dart:io` or `Image.file` methods.
- Browser QR JPEG download instead of native `gal` gallery APIs, plus constrained-width referral card rendering on desktop.
- Browser product share/copy fallback and product landing page routing; `shopapp-cf253.web.app` links remain distinct from the web Hosting target and from the requested recharge URL.
- Firebase Hosting/PWA assets and branded icons from the web project, instead of generic Flutter template icons in the app archive.
- The web project already has the server-side authorization helper. The app's redundant duplicate helper declaration and commented-out admin promotion code were not introduced.
- Native Gradle/Xcode/OS notification extension files, platform launch assets and empty placeholder files are not part of the Flutter Web deliverable.

## Validation actually run

- `python tool/validate_web_merge.py`: **PASS** for Dart delimiter/string/comment and local import scans (**258 Dart files**), JSON/YAML parsing, and required integration markers.
- Cloud Functions: **36 JavaScript syntax checks PASS**.
- Cloud Functions: **44 Node regression tests PASS**.
- **Not executed:** `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build web`, in-browser manual flows, Firebase emulator/rules tests, and production deployment. Flutter/Dart SDK and Firebase credentials were not available in this execution environment.

## Build and deploy

On a machine with Flutter SDK / Firebase CLI, from this directory:

```sh
flutter pub get
flutter analyze
flutter test
python tool/validate_web_merge.py
flutter run -d chrome --dart-define=FIREBASE_APP_CHECK_WEB_KEY=YOUR_RECAPTCHA_SITE_KEY
flutter build web --release --dart-define=FIREBASE_APP_CHECK_WEB_KEY=YOUR_RECAPTCHA_SITE_KEY
```

Before deploying rules that deny direct product creation, deploy the `createShopProduct` callable and ensure deployed clients use it. Review the Firebase Hosting alias (see `WEB_DEPLOYMENT.md` and the earlier `APP_TO_WEB_MERGE_REPORT_2026-10-24.md`). The browser deployment should be performed only after testing credentials, notifications, map, video, product creation, recharge tab, and link flows.
