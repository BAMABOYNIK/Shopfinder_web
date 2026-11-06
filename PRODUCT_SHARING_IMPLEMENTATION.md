# Product sharing and product deep links

This repository now includes an implementation of native product sharing and
product landing URLs for ShopFinder. This document describes the remaining
**release and deployment steps**; the ZIP is code, not a deployed app.

## User experience

- The **share icon** on customer and shopkeeper product detail screens opens the
  device's **native share sheet**. The options shown are apps installed on the
  user's phone that accept shared text links (WhatsApp, Messages, etc.).
- The message includes the product name and its canonical link:
  `https://shopapp-cf253.web.app/product/<PRODUCT_ID>`.
- When another user taps the link with the app installed, Android verified App
  Links, or configured iOS Universal Links, open the product inside ShopFinder.
- Product detail data is **fetched by product ID from Firestore** rather than
  trusting fields passed in the URL. A deleted or missing product gets an
  unavailable-product screen and a browse-products action.
- When the app is not installed, the link opens a small web product page with
  product photo/name/price, Open in App and Google Play buttons. The HTML includes
  Open Graph tags so WhatsApp and other link preview clients can show the product.
- On a **fresh Android installation from Google Play** started by the landing
  page, the Play install referrer holds `product_id`; the app recovers it on first
  launch, and opens it once the user is signed in/registered and the dashboard is
  ready. On other Android stores or sideloaded installs this is not guaranteed.
- Product IDs persist locally while the user completes login, registration or
  onboarding. Existing `/register?ref_code=...` referral links are handled by
  the same app_links listener and remain supported.

**Important social-platform limitation:** A native share sheet cannot force
WhatsApp to offer *My Status*, Instagram to offer *Stories*, or guarantee a
clickable status/story sticker. These apps decide which share destinations they
show for a plain text URL. When supported by the receiving app the link can be
posted; otherwise the user may need to copy and paste the link. A fully branded
photo-based Status/Story composer and deep platform SDK integrations would be
separate features.

## Files

- `lib/app/data/services/product_sharing_service.dart`: canonical URL and native
  share sheet (`share_plus` was already a project dependency).
- `lib/app/data/services/product_deep_link_service.dart`: cold/warm link parsing,
  pending IDs, first-install Android Play referrer (`app_links`,
  `play_install_referrer`, and `shared_preferences` already installed).
- `lib/app/modules/customer/customer_product_details_screen/shared_product_screen.dart`:
  re-fetch and show the exact product or an unavailable-product view.
- `lib/main.dart` + `customer_bottom_nav_bar.dart`: initialization and
  post-authentication pending link handling.
- Customer + shopkeeper product details: active share buttons. Existing
  referral service is now a link-dispatch *handler*, not a second stream.
- AndroidManifest and iOS Info.plist/Runner.entitlements: URL handling.
- `functions/product_share_landing.js`, export from `functions/index.js`, and
  `firebase.json`: dynamic web landing, preview metadata, and hosted routing.
- Unit tests: `test/product_sharing_links_test.dart` and
  `functions/test/product_share_landing.test.js`.

## One-time deployment steps

1. **Verify Google Play App Signing certificate.** The Firebase Hosting app
   target already contains `public/.well-known/assetlinks.json` for Android,
   associated with `com.codenest.shopfinder`. Compare its SHA-256 fingerprint
   to the **Play Console > App integrity > App signing key certificate** for
   the *distributed app*. Add or correct the fingerprints if necessary. A
   local debug key is different; a debug APK may not automatically verify.

2. **Deploy the app hosting target and the new Cloud Function** from project
   root (Firebase CLI must be authenticated for project `shopapp-cf253`):

   ```sh
   firebase deploy --only functions:productShareLanding,hosting:app
   ```

   The hosting rewrite for `/product/**` is **before** the site's catch-all
   `/index.html` rewrite. Cloud Functions deployment may require Firebase
   billing (Blaze). Do not deploy the *shopfinder* legal-site target instead
   of the *app* target.

3. **Finish Apple Universal Links before iOS production release.** The actual
   Apple Developer Team ID was not present in the uploaded project, so a
   deployable AASA file **could not be safely generated**. Find your Apple
   Team ID and replace `REPLACE_APPLE_TEAM_ID` in:

   `docs/apple-app-site-association.example.json`

   Save the result as
   `public/.well-known/apple-app-site-association` (**no extension**).
   Deploy hosting again, verify that it is served from
   `https://shopapp-cf253.web.app/.well-known/apple-app-site-association`
   with `application/json`, and enable the **Associated Domains** capability
   for the release provisioning profile. The entitlement already contains
   `applinks:shopapp-cf253.web.app`.

4. **iOS fresh installs:** iOS does not expose an equivalent to the Android
   Play Install Referrer. The web landing **preserves the same product on the
   web**, and its Open in App button works for an installed app via the
   registered `shopfinder://` scheme. Automatic *post-App-Store-install* opening
   of the exact product requires a separate supported deferred-deep-link
   service or an explicit user handoff. Add your actual App Store listing URL
   when you have an approved iOS listing. Do not substitute the discontinued
   Firebase Dynamic Links product (shut down in August 2025).

5. Rebuild and release the Android and iOS app versions with the modified
   manifest/entitlements and Dart code. Hosting deployment alone does not
   install deep-link handlers on devices running an older app version.

## QA checklist

- Log in on Android, open a product, share using WhatsApp/Messages. Confirm
  text includes `https://shopapp-cf253.web.app/product/<id>`.
- Tap the shared link on Android with the **signed, Play-distributed** app
  installed. Verify it opens **that exact product**, cold and warm.
- Test a product link while logged out; after login or registration it should
  open the product instead of getting lost during splash/onboarding.
- Open the same link without the app installed. Verify the hosted product page
  appears, includes the correct product image/name/price and the Play install
  button. Link previews may be cached by the receiving platform.
- Click Play from that web page and install from a real Play test track, then
  open the app and complete registration. Confirm the initial product opens.
- Use a deleted or invalid product ID and confirm a graceful error (no crash).
- Verify that existing referral URLs still open registration.
- When iOS AASA is configured, test Universal Links from Messages/Notes as well
  as the web landing's Open in App button. A link typed into the browser's
  address bar is not the same as a Universal Link tap.
- Check Android association with `adb shell pm get-app-links com.codenest.shopfinder`
  and test on a physical device. Android Settings may disable supported links.

## Validation performed on this patch

- Ran `node --check` on new and edited Node function files.
- Ran Node's tests for the new hosted product landing: **3 passed**.
- Parsed the edited AndroidManifest and iOS plist/entitlement files as XML.
- **Flutter/Dart SDK is not installed in this environment**, so `flutter test`,
  `flutter analyze`, platform builds, and device-level link sharing were not
  run. Run these checks before deploying.
