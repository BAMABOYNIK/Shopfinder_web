# ShopFinders - central app name (no Python)

This ZIP is the **complete ShopFinder_Web_Updated project provided by you**, with a central display-name system added. The existing Flutter package name, Firebase identifiers, routes, domains, store URLs and application data are deliberately untouched.

## Windows: change once, update everywhere supported

1. Extract the ZIP.
2. Double-click **`CHANGE_APP_NAME.bat`** in `ShopFinder_Web_Updated`.
3. Enter the name, e.g. `My Shopping App`.
4. The script uses **Dart (installed with Flutter)** to update web/PWA metadata, website text, and the generated branding values that Flutter and Firebase Functions read.
5. Rebuild your Flutter web app and redeploy Hosting and Functions as appropriate. Old deployed builds do not change automatically.

If Windows cannot find `dart`, add your Flutter SDK's `bin` directory to Windows PATH. **Python is not required.**

## Alternative: edit only one file

Change `branding/app_name.json`:

```json
{
  "name": "My Shopping App"
}
```

Then double-click **`SYNC_APP_NAME.bat`** or run `dart tool/sync_app_name.dart`. Editing the JSON alone is NOT enough for already-generated static files; synchronization is required. The included `tool/build_web.ps1`, `tool/build_web.sh`, `tool/run_web.ps1`, and `tool/run_web.sh` automatically sync from JSON before running Flutter.

On macOS/Linux:

```bash
./change_app_name.sh "My Shopping App"
# or, synchronize the existing JSON value
./change_app_name.sh
```

Dart CLI (Windows, macOS, Linux):

```bash
dart tool/sync_app_name.dart --name "My Shopping App"
dart tool/sync_app_name.dart --check
```

## What updates

- Flutter's app title and visible welcome/onboarding, copyright, help, settings, referral cards, share messages and local-notification labels.
- Web browser title, SEO description, iOS home-screen/PWA title, `web/manifest.json`.
- Foreground and background push notification fallback titles via `web/app_branding.js`.
- Public HTML pages under `hosting/shopfinder` (legal, support, privacy and terms branding).
- Generated Firebase Functions JSON; dynamic product-share pages, their social-media metadata, and display name fallbacks.

**Single source of truth:** `branding/app_name.json`. Generated files are `lib/app/config/app_branding.dart`, `web/app_branding.js`, `functions/app_branding.json`, along with synchronized web and Hosting metadata. App text reads `AppBranding.name`.

## Important boundaries

**This uploaded project is web-focused and does not contain `android/`, `ios/`, `macos/`, `windows/` or `linux/` project directories.** Accordingly this ZIP cannot update native launcher labels or native bundle display names. If you later merge it into a mobile Flutter project, the Android/iOS launcher names must also be configured in that project.

Brand names printed inside PNG/JPEG/SVG logo artwork and existing store listings are not regenerated. Existing domains, deep-link scheme (`shopfinder://`), email address, Firebase/project/package identifiers, and any bank/payment processing descriptors intentionally remain unchanged because altering those would require separate migration or verification.

If you use manual `flutter build web` (rather than `tool/build_web.*`), first run `dart tool/sync_app_name.dart`, then build. If using CI, the added branding check detects unsynchronized JSON.

## Deploy the new name

- Run your usual Flutter web build (`tool/build_web.ps1` / `tool/build_web.sh`) and deploy the web Hosting target used by your project.
- Deploy the legal/support Hosting target if you publish files from `hosting/shopfinder`.
- Deploy changed Firebase Functions if you want server-generated product landing/social previews and server-side display-name fallbacks updated.

## Verification notes

- No Python or third-party Dart dependencies are used by the branding sync script.
- The JavaScript files can be syntax-checked with `node --check`.
- Run `dart tool/sync_app_name.dart --check`, `flutter analyze`, `flutter test`, and your full build on a machine with the Flutter SDK. They were not run here because that SDK is unavailable in this environment.
