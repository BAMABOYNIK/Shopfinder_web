# Security/configuration changes — 2026-10-07

This copy was prepared so the full Web project can be stored in Git without
committing environment-specific Maps configuration or server secrets.

## Web

- Added a dedicated `WEB_MAPS_API_KEY` configuration path for a separate browser
  Maps key.
- `web/shopfinder_config.js` is now local/generated and gitignored.
- Added `web/shopfinder_config.example.js` with empty placeholders.
- Added `tool/configure_web.*`, `tool/run_web.*`, and updated `tool/build_web.*`.
- The generated Web config supports an optional public Web Push VAPID key.
- Firebase Hosting no longer gives all JavaScript an immutable one-year cache;
  `shopfinder_config.js` is explicitly non-cacheable to make key rotation safe.
- Web deployment docs now require Website/HTTP-referrer restrictions and only
  Maps JavaScript API + Geocoding API for the current source.

## Android platform inside this Flutter project

- Android Maps now prefers `MAPS_API_KEY` and accepts legacy
  `MAPS_API_KEY` as a fallback.
- Release builds fail clearly when release signing or the Android Maps key is
  missing, while debug/profile setup remains usable.
- Signing credentials and Maps credentials remain separate.

## Credential policy

- Firebase client configuration files remain in source; they are client
  identifiers and must stay restricted to Firebase APIs.
- Razorpay/Bulkpe/server secrets remain server-side in Secret Manager/Functions
  configuration.
- Service-account JSON private keys, `.env`, signing keystores, and
  `android/key.properties` remain excluded from Git.
