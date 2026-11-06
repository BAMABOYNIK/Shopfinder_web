# ShopFinders Maps key flow (preferred)

## Android

This project now uses the same Android flow as the main ShopFinders project:

1. `MAPS_API_KEY` environment variable, or
2. Gradle property `MAPS_API_KEY`, or
3. blank when neither is supplied.

`android/app/build.gradle.kts` injects the resolved value into the manifest placeholder:

```xml
android:value="${MAPS_API_KEY}"
```

The key is therefore not hardcoded in `AndroidManifest.xml` or committed to Git.
A production release intentionally fails when `MAPS_API_KEY` is missing.

Use a dedicated Google Cloud Android Maps key restricted to:
- Android apps
- package `com.codenest.shopfinder`
- the SHA-1 fingerprints actually used to sign the app
- only the Maps APIs the Android app needs

Do not use the Firebase `current_key` from `google-services.json` as the Maps key.

## Web

Web uses a separate browser Maps key through `WEB_MAPS_API_KEY`.
Run `tool/configure_web.ps1` / `tool/configure_web.sh` (or the provided run/build wrappers), which generates the gitignored `web/shopfinder_config.js`.

Use a dedicated Google Cloud browser key restricted by Website/HTTP referrers and only the Web Maps APIs this project needs (currently Maps JavaScript API and Geocoding API).

The Android and Web keys should remain separate because their application restrictions are different.
