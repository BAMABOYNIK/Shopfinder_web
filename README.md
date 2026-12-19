> For the shared MonoMart backend and current web rollout, follow [START_HERE.md](START_HERE.md) first.

# Monomart — Flutter Web

This project is the web counterpart of the Monomart Flutter app. The October 2026 web-only integrations and the latest app changes are merged. See `APP_TO_WEB_MERGE_REPORT_2026-11-02.md` for the file-by-file scope, security notes, and test results.

## Run in a browser

```sh
flutter pub get
flutter analyze
flutter test
export WEB_MAPS_API_KEY='YOUR_RESTRICTED_WEB_MAPS_KEY'
./tool/run_web.sh
```

Build: `./tool/build_web.sh`. Configure Firebase App Check with the web reCAPTCHA site key (see `WEB_DEPLOYMENT.md`). To change branding, edit `branding/app_name.json` and run `dart tool/sync_app_name.dart`; verify with `dart tool/sync_app_name.dart --check`.

The package ID `shopfinder`, Firebase site aliases, existing URLs and Google Play application ID intentionally stay unchanged: changing a display name doesn't migrate deployed services.

The new Union Bank verification flow is **off by default** and needs backend deployment, emulator tests and explicit Firestore configuration; see `functions/MONOMART_UNION_BANK_SETUP.md`. No live payments or bank transfers were performed.
