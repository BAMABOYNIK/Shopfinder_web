> For the shared MonoMart backend and current web rollout, follow [START_HERE.md](START_HERE.md) first.

# ShopFinders Web / iPhone PWA deployment

This project is prepared as a mobile-first Flutter Web/PWA build. It keeps the
existing Firebase project while adapting Android/iOS-only behavior for browsers.

## What is already adapted

- Firebase Storage uploads use browser-safe byte uploads.
- Image previews avoid `dart:io` on Web.
- Google login uses Firebase Auth's browser flow on Web.
- Address forward/reverse geocoding uses the Google Maps JavaScript Geocoding
  Service on Web and the existing native geocoding path on mobile.
- `image_cropper` Web assets are included.
- Browser history is used instead of Android's hardware-back/exit behavior.
- Notification permission is not requested automatically on Web.
- PWA metadata and iPhone Home Screen support are configured.
- Firebase Hosting target `app` publishes `build/web`.

## 1. Create a SEPARATE Google Maps key for Web

Do not reuse the Android/Firebase API key for the website.

In Google Cloud Console -> APIs & Services -> Credentials:

1. Create a new API key named, for example, **ShopFinder Web Maps**.
2. Under **Application restrictions**, choose **Websites**.
3. Add only the website origins you actually use, for example:
   - `https://shopapp-cf253.web.app/*`
   - `https://shopapp-cf253.firebaseapp.com/*` if you use that Hosting URL
   - `https://YOUR_CUSTOM_DOMAIN/*` if applicable
   - for local development, authorize the exact localhost origin/port used by
     your dev server when required.
4. Under **API restrictions**, choose **Restrict key** and authorize:
   - **Maps JavaScript API**
   - **Geocoding API**

The current Web source uses the Maps JavaScript API and its Geocoding Service.
It does not currently require Places API. If you later add a Places library or
Places autocomplete, authorize the matching Places API then.

A browser Maps key is visible in the final website by design. Security comes
from Website/HTTP-referrer restrictions plus narrow API restrictions. The source
project keeps the real value out of Git so that it is not accidentally reused
on Android or committed as environment-specific configuration.

## 2. Configure the Web key locally

`web/shopfinder_config.js` is gitignored, generated from `WEB_MAPS_API_KEY`, and
intentionally absent from this source package. There is no hardcoded Maps key
or fallback to the Firebase key. Configuration fails if the Maps key is missing,
empty or contains characters outside letters, digits, underscores and hyphens.

Use `tool/run_web.*` and `tool/build_web.*` so configuration runs every time.
Plain Flutter commands do not automatically inject environment variables into
`web/index.html`. If using them directly, run `tool/configure_web.*` first in
the same environment and regenerate whenever the key changes.

These scripts read exported process environment variables; they do not load
`.env` or `web.env` files automatically.

### Windows PowerShell

```powershell
$env:WEB_MAPS_API_KEY="YOUR_DEDICATED_WEB_MAPS_KEY"

# Optional. Only set this after Web push is actually configured.
$env:WEB_PUSH_VAPID_KEY="YOUR_PUBLIC_VAPID_KEY"

.\tool\configure_web.ps1
```

### macOS/Linux

```bash
export WEB_MAPS_API_KEY='YOUR_DEDICATED_WEB_MAPS_KEY'
export WEB_PUSH_VAPID_KEY='YOUR_PUBLIC_VAPID_KEY'   # optional
./tool/configure_web.sh
```

Never put the real Maps key into `web/shopfinder_config.example.js`.

If an older Git repository already tracks `web/shopfinder_config.js`, stop
tracking it once:

```bash
git rm --cached --ignore-unmatch web/shopfinder_config.js
git add .gitignore web/shopfinder_config.example.js
```

This does not delete your local generated config file.

## 3. Firebase Authentication

In Firebase Console -> Authentication -> Settings -> Authorized domains, make
sure the Hosting/custom domains you use are authorized.

Google Sign-In must also be enabled under Authentication providers.

## 4. Firebase App Check for Web (optional until enforcement is enabled)

Register the Web app in Firebase App Check and create the Web reCAPTCHA site key
required by your selected App Check provider.

For a release build:

```powershell
$env:FIREBASE_APP_CHECK_WEB_KEY="YOUR_WEB_APP_CHECK_SITE_KEY"
```

The build helpers pass that value through as a Dart define. Do not confuse this
with the Google Maps browser key.

## 5. Run locally

### Windows

```powershell
$env:WEB_MAPS_API_KEY="YOUR_DEDICATED_WEB_MAPS_KEY"
.\tool\run_web.ps1
```

### macOS/Linux

```bash
export WEB_MAPS_API_KEY='YOUR_DEDICATED_WEB_MAPS_KEY'
./tool/run_web.sh
```

## 6. Build the Web project

### Windows

```powershell
$env:WEB_MAPS_API_KEY="YOUR_DEDICATED_WEB_MAPS_KEY"
# optional:
$env:FIREBASE_APP_CHECK_WEB_KEY="YOUR_WEB_APP_CHECK_SITE_KEY"
.\tool\build_web.ps1
```

### macOS/Linux

```bash
export WEB_MAPS_API_KEY='YOUR_DEDICATED_WEB_MAPS_KEY'
./tool/build_web.sh
```

The output is:

```text
build/web/
```

The built JavaScript/site necessarily contains the Web Maps browser key. That is
normal. Never use a server-secret key in browser code.

### CI environment

Set `WEB_MAPS_API_KEY` in the CI job environment and run `./tool/build_web.sh`
before deploying `build/web`. For GitHub Actions, map a repository secret to the
build step environment:

```yaml
- name: Build ShopFinders Web
  env:
    WEB_MAPS_API_KEY: ${{ secrets.WEB_MAPS_API_KEY }}
  run: ./tool/build_web.sh
```

The job must already have Flutter installed. This is a step example, not a
complete deployment workflow. The scripts stop on missing/invalid configuration;
no key is fetched from Google Cloud at browser runtime.

## 7. Deploy to Firebase Hosting

```bash
firebase deploy --only hosting:app
```

`firebase.json` marks `shopfinder_config.js` as non-cacheable so a future Web
Maps key rotation is not stuck behind a long browser/CDN cache.

## 8. What belongs in Git and what does not

Safe/expected to commit:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `macos/Runner/GoogleService-Info.plist`
- `lib/firebase_options.dart`
- `web/shopfinder_config.example.js`
- source code, Firebase rules/configuration, docs, and Functions source

Do not commit:

- `web/shopfinder_config.js` with a real Web Maps key
- `.env` / `functions/.env`
- `functions/serviceAccountKey.json`
- Android signing `.jks` / `.keystore`
- `android/key.properties`
- Razorpay/Bulkpe webhook/API secrets

Firebase client API keys identify the Firebase project; they are not equivalent
to server credentials. Keep their API restrictions limited to Firebase APIs.

## 9. Web push notifications

The current Web-ready app intentionally does not request notification permission
at startup. If Web push is added later, use a user-triggered **Enable
notifications** action, configure the Firebase messaging service worker, and
then use the public VAPID key. Do not treat the VAPID public key as a private
server secret.

## 10. iPhone usage

For the closest app-like experience on iPhone:

1. Open the HTTPS website in Safari.
2. Tap **Share** -> **Add to Home Screen**.
3. Launch ShopFinders from the Home Screen icon.
4. Grant location/camera/photo permissions only when the related feature is used.
