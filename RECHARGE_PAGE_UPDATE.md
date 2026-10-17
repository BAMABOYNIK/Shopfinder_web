# Recharge page update

The original Active Plan tab, current package details, Firestore streams and recharge history are unchanged. The original two-tab layout and other app screens are preserved.

Only Recharge Plans content is replaced with account-service information and plain selectable `shopfinder.web.app` text. The independent website is https://shopfinder.web.app/. No website launch, direct payment link, custom copy button or payment initiation is added.

The unused Flutter recharge controller and Razorpay Flutter dependency are removed. Existing Firebase backend/web recharge files are unchanged. Server-side service account credentials and generated local caches are excluded from this archive.

## Build the Play Console bundle locally

Flutter is not installed in the editing environment, so no AAB or Flutter analyze/build verification is included.

1. Run `flutter pub get` and `flutter analyze` with your Flutter SDK.
2. Configure `android/key.properties` with your existing upload keystore (storePassword, keyPassword, keyAlias, storeFile). Do not commit credentials.
3. Supply the dedicated Android Maps key through `MAPS_API_KEY` (`MAPS_API_KEY` is also accepted).
4. If version code 3 is already uploaded, increment the build number in pubspec.yaml or use `--build-number` with the next unused code.
5. Run `flutter build appbundle --release`.
6. Upload `build/app/outputs/bundle/release/app-release.aab` to Play Console.

The current application ID remains com.codenest.shopfinder and version remains 1.0.1+3.
