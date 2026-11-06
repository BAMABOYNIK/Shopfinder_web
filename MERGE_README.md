# ShopFinder single-version update

The second attachment is the base project. The first attachment supplies all
non-distribution source updates. Customer and shopkeeper features remain in
one app, with the original package ID `com.codenest.shopfinder` and the updated
version `1.0.1+3`.

## What is included

- Wishlist feedback, saved-state handling, live wishlist refresh, and canonical
  Firestore document IDs for products, shops and categories.
- Local-first shop feeds with nearest eligible shops filling sparse locations;
  geographic product sections use the broader eligible catalog with the
  existing pagination. Category full pages merge matching catalog products.
- Updated product cards, discovery loading placeholders, home styling,
  introduction copy, referral tabs/history and referral-link QR code.
- Updated shop dashboard messages. Existing order/enquiry buttons still show
  the supplied project's Coming Soon messages; this merge does not invent
  functionality beyond the first project.
- Help/Support now contains the introduction/policy and feedback actions
  previously shown in Settings. Updated hosted legal/contact pages are included.
- Admin notification backend functions `sendAdminNotification` and
  `listAdminNotificationCampaigns`, retaining their required admin custom claim.
  These are backend endpoints; the supplied update does not add an admin UI.
- Controller lifecycle fixes from the first project, including removal of
  duplicate Add Product and Product Details route bindings.
- Updated Get/Firebase Core dependencies and lockfile, release signing setup,
  Maps key configuration and ignore rules.

## Single app behavior

Use `lib/main.dart`, one `pubspec.yaml`, the standard Android build and
`AppRoutes.routes`. All 35 original route-to-screen mappings are preserved.
Become a Shopkeeper opens the original in-app onboarding screen; My Shop opens
the original shop dashboard. Razorpay, shop creation, products, collections,
gallery, timings, location, insights, referrals and other existing modules remain.
The original native product crop and exit-vibration activity is preserved.

The Play/Direct flavors, separate entry points/dependency profiles, customer-only
route split, shopkeeper website interception, Direct APK updater, update
metadata and distribution scripts are excluded. Firebase App Check's existing
Play Integrity provider and the existing install-referrer dependency are retained;
they are part of the original app, not the removed build split.

## Full-project ZIP

Extract the project, then run commands from its root:

```bash
flutter pub get
flutter analyze
flutter test
```

For Android Maps, use a dedicated Android-restricted Maps key. Prefer the
`MAPS_API_KEY` build environment variable. The Gradle file still accepts
`MAPS_API_KEY` for compatibility. The manifest does not embed a key in source.

macOS/Linux example:

```bash
export MAPS_API_KEY='your-dedicated-android-maps-key'
flutter run
```

PowerShell example:

```powershell
$env:MAPS_API_KEY = 'your-dedicated-android-maps-key'
flutter run
```

For a signed release, copy `android/key.properties.example` to
`android/key.properties` and fill in the signing values. Use the same signing
identity as the app you are updating, and choose a build number above the
highest one already published/installed. The normal commands are:

```bash
flutter build apk --release
flutter build appbundle --release
```

No flavor or alternate Dart entry-point flag is required. Android compile/target
SDK 36 and NDK 27.0.12077973 are retained from the supplied projects.

## Updates-only ZIP

This ZIP is intended for the **second attachment**, not the first split project.
Extract it to a separate folder. It contains replacement/new files at their
original relative paths, this README, a hash manifest, and `apply_updates.py`.

Recommended: apply the complete update with Python 3:

```bash
python apply_updates.py /path/to/your/second-project --apply
```

For a path containing spaces, quote the path. Omit `--apply` to preview. The
helper checks the second project's original file hashes, stops on conflicting
local edits, backs up replaced/deleted files inside the target project, copies
all update files, and removes the obsolete Flutter counter-template test.
An already-applied update is accepted. It does not run Flutter or deploy anything.

Manual alternative: copy all files except `apply_updates.py` into the second
project's root, preserving relative paths and replacing matching files. Delete
`test/widget_test.dart`, which is the obsolete counter-template test removed in
the first project. Do not replace entire `lib`, `android`, or `functions` folders;
merge their contents so unchanged files remain. Then run:

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
```

## Backend and hosting

The app retains the supplied Firebase project configuration. To activate the
updated admin notification endpoints and hosted page content, deploy the
included backend and hosting from your configured Firebase environment after
review/testing. For example:

```bash
cd functions
npm ci
npm test
cd ..
firebase deploy --only functions,hosting:shopfinder
```

No backend, rules, hosting or account settings were deployed during this merge.
Existing Firebase permissions, payment configuration and admin custom claims
remain necessary for the relevant features.

## Verification

Checks completed here:

- All 35 original route-to-screen mappings match the second project.
- All 34 changed files outside the four distribution-sensitive files match
  the first project byte-for-byte.
- Original native MainActivity and profile shopkeeper navigation are preserved.
- No Play/Direct split references or APK installation permission remain in the
  app/build sources.
- JSON/YAML and Android XML parse; local Dart imports and referenced assets resolve.
- Controller lifecycle and single-app static checks pass.
- All backend JavaScript passes Node syntax checks; 14 backend tests pass,
  including admin authorization, audience filtering, batching and failure handling.

Repeat the static checks with Python 3 plus PyYAML, Node and npm:

```bash
python -m pip install PyYAML
python tool/validate_project.py
```

Flutter and the Android SDK are unavailable in the merge environment. Flutter
analysis/tests, Gradle compilation, signing and device behavior were not run.
Test login/guest access, profile edit, browsing/location/maps, wishlist,
referrals/QR, feedback, notifications and shopkeeper/recharge flows on your
development machine before release.

## 25 October 2026 incremental app-to-web sync

The latest app's shop product cards, product details/pricing, notification visuals,
shop dashboard menu and referral-link duplicate guard have been synchronized to
this web project. On the Recharge Plans page, **Shopfinder.web.app is a clickable
HTTPS link** as explicitly requested. Browser-specific file uploads, Google sign-in,
QR downloads, deep links, web maps and branded PWA assets remain unchanged.
See `APP_TO_WEB_MERGE_REPORT_2026-10-25.md` for a full change/validation record.
