# Secure API setup

## Android Maps

The Android implementation matches the main ShopFinders project. The real key is not stored in source files.

`android/app/build.gradle.kts` reads `MAPS_API_KEY` from an environment variable or Gradle property and injects it into `${MAPS_API_KEY}` in `AndroidManifest.xml`.

A release build fails if the key is missing. Debug/profile builds can still open without release signing configuration.

Recommended Google Cloud restrictions:
- Application restriction: Android apps
- Package: `com.codenest.shopfinder`
- Add only required SHA-1 fingerprints
- API restriction: Maps SDK for Android (plus another Maps API only if the app actually uses it)

## Web Maps

Web uses a different key because browser restrictions are different from Android restrictions.

Set `WEB_MAPS_API_KEY` in your local/CI environment and use the scripts under `tool/`. They generate `web/shopfinder_config.js`, which is gitignored.

Recommended Google Cloud restrictions:
- Application restriction: Websites / HTTP referrers
- Allow only your production domains and localhost while developing
- API restriction: Maps JavaScript API and Geocoding API for the current Web implementation

## Backend secrets

Keep server credentials such as Razorpay secrets, webhook secrets, private service-account keys, signing keys, and real `.env` files out of Git. Continue using Google Secret Manager / deployment environment configuration for backend secrets.
