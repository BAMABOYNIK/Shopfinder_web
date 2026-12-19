# ShopFinder — Latest app changes merged into Flutter Web

**Merge date:** 24 October 2026  
**Input A (latest app):** first uploaded ZIP, `working_product`  
**Input B (web baseline):** second uploaded ZIP, `ShopFinder_Web_Complete`  
**Delivered project:** `ShopFinder_Web_Updated`

## What was integrated

### Product quota and recharge

- Shopkeepers can publish **five free active product listings** when they have no qualifying paid package. Dashboard and add-product screens show/check the effective allowance, with an upgrade/recharge dialog when full.
- New backend callable **`createShopProduct`** validates the authenticated shop owner and enforces quota in a Firestore transaction, including concurrent requests. It also covers product-copy flows. Direct browser/mobile Firestore product creation is denied in `firestore.rules` to prevent quota bypass. Soft-deleted items do not count, and the rules prevent client-side undeleting to bypass the limit.
- An active paid plan must have a valid package ID, `active` status, a future expiry and a positive product limit; a zero or missing limit does not mean unlimited.
- Customer-facing catalogues, related products, shop detail listings and map results respect active recharge status, without deleting shopkeepers' existing data, wishlists or recent activity. Customer detail/shop routes check eligibility before displaying protected content.
- Recharge page handles missing package IDs and allows copying the recharge website link. Existing external website navigation remains intact.

### Auth, referrals and links

- Updated email/Google registration, referral-code handling, and signed-in referral link guards. Google browser OAuth remains **Firebase `signInWithPopup`**, not an incompatible native Google Sign-In widget flow. Google **login** no longer silently creates a new account; new Google account creation goes through registration.
- Latest deep-link interface is routed through a web-compatible `ProductDeepLinkService` façade. The original `ShopFinderLinkService` remains the single URI dispatcher for browser query links, mobile App Links and Android installation referrer recovery.
- Referral QR/full-card **browser JPEG download** was preserved instead of copying native gallery APIs (`gal`). Referral codes are normalized to uppercase.
- Browser product sharing, the product-link copy action, landing-function HTML/social-preview and shared-product-to-web routing are preserved. The admin/user notification UI and default action buttons were updated.

### Seller interface and platform compatibility

- Updated shop activation guide visual treatment and added per-session dismissal guard; retained the original web dashboard collection navigator and activation menu wiring.
- Added shopkeeper product count/quota indicator, enabled product enquiry navigation and kept the other web dashboard functions.
- Product image card ordering was updated while preserving browser-safe `XFile` previews, byte-based Firebase uploads, web-compatible crop/video implementations, Maps browser permissions/geocoding, web splash/scroll behavior, App Check reCAPTCHA and existing Firebase Hosting targets.
- Bumped app version to `1.0.9+19` while keeping the web-only dependencies and config.
- Removed a duplicate activation state declaration during integration and removed an unnecessary, untagged customer-details controller binding (the details screen manages a tagged controller itself).

### Key touched/added paths

- `lib/app/data/services/firestore_service.dart`, `firestore_service2.dart`, `customer_catalog_visibility.dart`, `product_quota_service.dart`, `product_deep_link_service.dart`, `firebase_auth_service.dart`, `shopfinder_link_service.dart`
- `lib/app/data/models/shop_model.dart`; dashboard, map, catalogue, product details, referral, auth, recharge and notification modules
- `lib/app/modules/customer/customer_widgets/customer_recharge_gate.dart`, `wishlist_heart_button.dart`
- `lib/app/modules/shopkeeper/widgets/product_limit_dialog.dart`, add-product and shop-dashboard modules
- `functions/index.js`, `functions/shop_product_quota.js`, `functions/product_quota_policy.js`, notification functions/tests, `firestore.rules`
- `functions/product_share_landing.js` (kept the web landing version), Firebase Hosting configuration and referral web entrypoint
- `tool/validate_web_merge.py` (repeatable backend/static regression checks)

## Validation that WAS actually performed

| Check | Result |
|---|---|
| Dart source scan: delimiters, string/comment termination, local imports | **PASS**, 257 Dart files |
| JSON and YAML configuration parsing | **PASS** (pre-existing empty placeholder JSON skipped) |
| JavaScript syntax using `node --check` | **PASS**, 36 Cloud Functions JavaScript files |
| Cloud Functions Node regression tests using `node --test` | **PASS**, 44 tests, zero failures |
| Cross-feature source integration markers | **PASS** |
| Flutter `pub get`, `flutter analyze`, Dart/Flutter widget tests, browser compile | **NOT RUN** — Flutter/Dart SDK is unavailable in this execution environment |
| Firebase emulator integration and production deployment | **NOT RUN** — needs your project credentials/emulators |

The tests above establish *source-level* and backend-test coverage, not full end-to-end browser or production validation.

## Build & launch locally

From this ZIP's project root, in a machine with a matching **Flutter SDK** and Firebase credentials:

```bash
flutter pub get
flutter analyze
flutter test
python tool/validate_web_merge.py
flutter run -d chrome --dart-define=FIREBASE_APP_CHECK_WEB_KEY=YOUR_RECAPTCHA_SITE_KEY
flutter build web --release --dart-define=FIREBASE_APP_CHECK_WEB_KEY=YOUR_RECAPTCHA_SITE_KEY
```

**Configuration:** The existing `WEB_DEPLOYMENT.md` documents your browser-restricted Google Maps key and creation of `web/shopfinder_config.js`. Do not publish a server API key/secret to the browser. Some native-only plugin support is intentionally not activated on web (e.g. OS notification permission at startup).

## Firebase deployment order — important

1. Review Firebase project IDs, `.firebaserc`, live rules, current app versions and data/backups first. This source targets the Firebase project referenced in the original web ZIP; no deployment was carried out here.
2. **Deploy `functions:createShopProduct` before `firestore.rules`.** The rule change rejects all direct client creates, so un-updated mobile/web versions that still write products directly **will no longer be able to add listings** after rules deployment. Publish updated clients or plan a controlled migration before enforcing the rule.
3. Deploy the updated Cloud Functions and rules once compatible clients are ready (example, adjust to your environment):

   ```bash
   firebase deploy --only functions:createShopProduct,functions:productShareLanding,firestore
   ```

4. Build the Flutter site and deploy **`hosting:app`** only after verifying your deployment alias. The original website, account deletion and legal pages are intentionally retained.
5. **Separate link domains:** The existing web Hosting target serves `shopfinderonline.web.app`, but app/QR sharing uses `shopapp-cf253.web.app`. The latter is a **different Hosting site**. Adding the product-landing rewrite to the web project does *not* automatically update the canonical mobile links. Follow `PRODUCT_LINKS_WEB_SETUP.md` to integrate the canonical site's rewrite without breaking Android verified App Links or that site's static files.
6. Run Firebase security rules/emulator tests and manually verify browser login/registration, Google popup, referral-link registration, product quotas (including two concurrent adds), paid-plan expiry, customer visibility, JPEG download, product sharing, map, videos and push/admin notification display.

## Known limitations and non-transferred components

- This is a **Flutter Web source project**, not a native Android/iOS release and not a precompiled `build/web` directory. Native launcher icons, Gradle settings, iOS notification extensions, device gallery APIs and unrelated native code were intentionally **not copied** from the first ZIP. Equivalent web behavior was retained or adapted where meaningful.
- Firestore documents remain readable under the current `products` collection security rules; **customer-facing recharge visibility is enforced in application navigation/query filtering**, not as a universal server-side prohibition on reading product documents. Stricter data privacy would require redesigning the product access/query model and Firestore rules.
- Browser and native notifications are not identical; the backend/action model is updated, but the browser cannot reproduce all Android/iOS notification features.
- This merge preserves existing large commented legacy UI alternatives found in the web ZIP. Active code paths were reviewed/changed; the archive was not reformatted wholesale, minimizing regressions.
