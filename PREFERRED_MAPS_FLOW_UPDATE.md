# Preferred Maps flow update

This package supersedes the earlier "main-flow" package that fell back to Firebase `current_key` for Maps.

The preferred implementation is now:

- **Android:** dedicated Maps key -> `MAPS_API_KEY` environment/Gradle property -> Gradle manifest placeholder -> Google Maps SDK.
- **Web:** separate dedicated browser Maps key -> `WEB_MAPS_API_KEY` -> generated gitignored `web/shopfinder_config.js` -> Maps JavaScript API.
- **Firebase client keys:** remain for Firebase services; they are not reused as Maps keys.

The Android `build.gradle.kts` is the same implementation as the code from the main project supplied by the user.
