# Phase 16 — Production Launch Checklist

## Blockers before release

- Rotate the Firebase service-account key and Razorpay secret described in `docs/security/SECRET_ROTATION.md`.
- Run `flutter analyze`, `flutter test`, and `npm run lint` with zero release-blocking failures.
- Deploy and enforce Firestore rules, Storage rules, and required composite indexes.
- Enable Firebase App Check enforcement only after valid production tokens are visible for Android/iOS/web traffic.
- Verify that all callable functions reject unauthenticated callers and validate ownership/admin claims.
- Remove debug logs containing phone numbers, bank details, tokens, UIDs, or payment payloads.

## Build commands

Debug App Check:

```bash
flutter run \
  --dart-define=ENABLE_APP_CHECK=true \
  --dart-define=APP_CHECK_DEBUG=true \
  --dart-define=RAZORPAY_KEY_ID=rzp_test_xxx
```

Production Android:

```bash
flutter build appbundle --release \
  --dart-define=ENABLE_APP_CHECK=true \
  --dart-define=APP_CHECK_DEBUG=false \
  --dart-define=RAZORPAY_KEY_ID=rzp_live_xxx
```

## Reliability tests

- Launch with no network, slow network, expired auth token, denied location permission, and empty Firestore collections.
- Test pagination with at least 10,000 products and duplicate documents across page boundaries.
- Confirm pull-to-refresh clears discovery cache.
- Confirm failed wishlist/enquiry writes restore UI state and display a useful error.
- Confirm product, shop, and enquiry screens survive deleted documents.

## Security tests

- Attempt state/national visibility writes from an ineligible shop account.
- Attempt to edit another shop's product and enquiry.
- Attempt to write analytics counters directly from the client.
- Attempt admin configuration writes without the `admin` custom claim.
- Replay Razorpay webhooks and verify idempotent processing.

## Monitoring

- Enable Firebase Crashlytics and Performance Monitoring before staged rollout.
- Add alerts for Cloud Function error rate, latency, Firestore read growth, payment webhook failures, and notification failures.
- Start with a small staged rollout and monitor for at least one complete business cycle before 100% release.
