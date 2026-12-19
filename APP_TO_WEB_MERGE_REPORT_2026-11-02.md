# Monomart app → web implementation report (2 November 2026)

## Source projects

- Android/iOS Flutter source: `ShopFinders-new-play-app` ZIP.
- Existing Flutter Web source: `ShopFinder_Web_Updated` ZIP.
- Outputs: `Monomart_App_Updated` and `Monomart_Web_Updated`.

This is a merge of the projects, not a wholesale replacement of web code with mobile code: native-only APIs would make browser builds fail. Web-specific integrations were retained and adapted around the newer shared app logic. No deployment or live bank transaction was performed.

## App features integrated with web

1. **Union Bank manual account verification**: new admin-only callable Cloud Functions, ₹1 CSV generation, per-batch frozen snapshots, exact transaction references, authenticated report import, checksum re-download, staged approvals/rejections, duplicate/cross-batch safety, audit records, transactionally reconciled status updates and notifications. This is a **manual bank-portal process**, not an automated ₹1 transfer. See `functions/MONOMART_UNION_BANK_SETUP.md`.
2. **Bulk payouts and withdrawal readiness**: manual Union Bank payout batches with status reconciliation, provider-routing updates, account-verification flags, and pending/verified customer payout-method labels. Existing customer withdrawal gate remains protected until explicitly activated and tested.
3. **Product detail and enquiries**: enabled the existing real enquiry/order-sheet handler, made the wishlist button usable on the active details-screen app bar, and aligned toast behaviour.
4. **Customer personalization and engagement**: merged latest customer engagement safeguards and nested Firestore preferences updates, preserving browser-compatible services.
5. **Discoverability and presentation**: synchronized launch/splash branding, logo references and shop-card sizing, and carried forward app-side customer/shop UI changes already present in the previous web merge.
6. **Brand consistency**: centralized `branding/app_name.json` (`Monomart`), regenerated public-facing HTML, PWA title/manifest/favicon/icon assets, legal site content, Cloud Functions share landing, app class names and title. Referrals, product sharing and legal links use shared configuration rather than stale labels.
7. **Security configuration**: new Firestore rule boundaries for Union verification batches, batch entries, imports and lookups (admin-readable, server-writable), plus a payout-method verification-status index override; both delivered projects share the same backend files and rules.
8. **Mobile native branding**: updated Android adaptive/legacy icons, iOS and macOS icon sets and Windows launcher icon to the app's existing text-free shopping-bag artwork; retained existing platform display-name settings already showing Monomart.

## Web functionality intentionally preserved

- Firebase browser Google-login popup and web App Check integration; notification prompts only after allowed browser actions.
- Browser geolocation and map loader, geocoding, web file uploads/cropping, video playback, product deep links and social/clipboard share fallback.
- Browser referral card image download, responsive shop layout, existing web recharges and web-specific product share landing route.
- Firebase Hosting aliases and deployed URLs, package imports, OAuth IDs and Play Store ID. **Those are identifiers, not display branding**. Changing them without coordinated migration breaks installed applications, links and authentication.

## Security and rollout notes

- **Backend first**: deploy/test the Functions and Firestore rules/indexes to the intended Firebase project before enabling Union Bank modes. `functions/MONOMART_UNION_BANK_SETUP.md` provides gated `walletSettings/default` settings. Never execute payout actions against actual bank credentials on an unreviewed release.
- **UI not admin console**: the Union Bank verification admin page described in the setup is part of a separate admin panel, not included in these two user-facing ZIPs. The shared backend supports it; do not mistake this merge for delivering that panel.
- **Do not switch providers automatically**: existing financial workflows and outstanding payouts must be reconciled first; the new flow is disabled until configured explicitly.
- **Platform credentials**: test Firebase App Check, OAuth redirect domains, push permission, browser media/file permissions, Hosting routing and payment-provider secrets per deployment environment.

## Local validation performed

- Static Dart delimiter/import cross-file checks and JSON/YAML load checks.
- JavaScript syntax checks on all Cloud Function `.js` files.
- Node backend regression suite, including Union verification, payouts and browser product-share landing: **45 tests passed** when the web project was validated.
- Flutter SDK and Android/iOS build tools were not installed in this environment. **`flutter analyze`, `flutter test`, `flutter build web` and mobile release builds were not run.** Source changes therefore are not a guarantee of compile, emulator or production compatibility.

### Recommended verification

```sh
cd Monomart_Web_Updated
flutter pub get
flutter analyze
flutter test
flutter build web --release
python tool/validate_web_merge.py

cd ../Monomart_App_Updated
flutter pub get
flutter analyze
flutter test
flutter build apk --release
python tool/validate_project.py
```

The app and web remain two independently buildable projects. Integrate and deploy shared Firebase Functions/Firestore **once per environment**, not twice.
