# Monomart Web: minimal Android + browser sharing update

This update starts from the Web ZIP supplied on 2026-11-03, not from a separately rewritten referral system. **Existing registration, Google login, referral validation, commission and wallet code has not been duplicated or replaced.**

## What changed (only integration)

- `lib/app/data/services/product_sharing_service.dart`: new shares use `https://monomart-share.web.app/p/<ID>` to display preview first. Existing `productShareLanding` Cloud Function still accepts old `/product/<ID>` links, though a previously installed Android version may intercept old links before the browser.
- `functions/product_share_landing.js`: keeps the existing product image/name/price metadata and product availability check. It now waits for a **View Product** click. On Android, the button uses a browser intent for the installed app and Google Play fallback; on other devices, it opens `https://monomart.web.app/?shared_product=<ID>`. A separate Android app/Play Store link remains for browsers with restricted intent handling.
- `branding/templates/public/index.html` and generated `public/index.html`: preserve Android referral → Play Install Referrer; on non-Android go to `https://monomart.web.app/register?ref_code=<CODE>`. Already-registered users remain subject to the existing login/signup checks.
- `lib/app/data/services/shopfinder_link_service.dart`: accepts the new live web host, reuses the existing browser `Uri.base`, referral parsing, stored pending-product ID, and login handling.
- `lib/app/routes/app_routes.dart`: declares browser entry routes that hand off to existing splash/link handling. No new registration screen or referrer backend added.
- `firebase.json`: splits the static share/preview Hosting target `sharing` from the full Flutter Web target `app`. `/product/` on the full Web app no longer gets intercepted by the preview function.
- `.firebaserc`: maps `sharing` to the `monomart-share` Hosting site; existing `app` mappings are retained.
- `branding/app_name.json` and generated settings: one source of truth for webBaseUrl; `tool/sync_app_name.dart` maintains it.

## Important: existing features reused, not duplicated

- Email and Google registration, referrer auto-fill and callable validation: unchanged.
- Existing-user guard during signup/login: unchanged.
- Referral commission, `applyReferral`, wallet, recharge and Cloud Functions: unchanged. The server-side rule for older accounts in the existing `applyReferral` callable is **not altered** by this sharing patch.
- Product details and pending product restoration after login: unchanged.

## Build and deploy

**Do not deploy without verifying** the Firebase project ID, Hosting site IDs, release app package name, and signing keys. Neither Flutter build nor live/device behavior could be verified here.

1. Check `firebase hosting:sites:list --project shopapp-cf253`. The site for `monomart-share.web.app` must exist. Hosting intentionally includes `public/.well-known/assetlinks.json` for Android verification; check its actual release signing certificate fingerprint. If the site ID differs, update `.firebaserc` before deploying.
2. From the project root, run `dart tool/sync_app_name.dart --check` then `node --test functions/test/product_share_landing.test.js functions/test/referral_redirect_page.test.js`.
3. Generate web Maps browser config and build using the existing `tool/build_web.sh` or `tool/build_web.ps1` (see `WEB_DEPLOYMENT.md`), not plain Flutter commands without the environment setup.
4. After verifying the actual deployed Cloud Functions codebase: `firebase deploy --project shopapp-cf253 --only functions:productShareLanding,hosting:sharing,hosting:app`. **Caution:** the current `app` target still maps both `monomart` and `shopfinderonline`; deploying it updates both. Adjust that mapping only if intentional.
5. Test Android installed/not-installed, iPhone Safari, desktop browsers, and logged-in/logged-out referral registration. Use a REAL product ID and referral code.

## Preview-first example

Share link: `https://monomart-share.web.app/p/PRODUCT123` → preview with product details → click **View Product** → Android intent/Google Play OR `https://monomart.web.app/?shared_product=PRODUCT123` → existing web product handler.

Referral example: `https://monomart-share.web.app/register?ref_code=ABCD1234` → Android existing app/store flow OR `https://monomart.web.app/register?ref_code=ABCD1234` → existing web registration and Firebase referral validation.

## Known limits

- Older Android versions may auto-intercept **old** `/product/ID` links, before a browser preview; new `/p/ID` links avoid the verified `/product/` pattern.
- Android deep-link/intent behavior varies by in-app browser and needs device testing.
- After Google Play installation, deferred exact-product restore depends on the Android app's Play Install Referrer implementation.
- Firebase App Check, Google Auth domains, Maps configuration, payments and device-specific browser capabilities require live environment verification.
- This source package excludes generated build output, IDE state and caches; running the existing build script recreates them.
