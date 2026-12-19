> For the shared MonoMart backend and current web rollout, follow [START_HERE.md](START_HERE.md) first.

# Final setup

This project copy includes the security/integration cleanup for Firebase Auth, Firestore allowlist rules, product analytics protection, referral/profile server APIs, wallet server-only writes, and shop verification protection.

## Before first build

```bash
flutter pub get
flutter analyze
```

## Validate Cloud Functions

```bash
cd functions
npm ci
npm test
cd ..
```

## Deploy backend and Firestore security

```bash
firebase deploy --only functions,firestore:rules,firestore:indexes
```

## One-time legacy password cleanup

Active users remove their old Firestore `password` field automatically after they sign in with the updated app. To remove the field from inactive legacy accounts too, use trusted Application Default Credentials (for example Google Cloud Shell), then run:

```bash
cd functions
npm ci
npm run cleanup:legacy-passwords
```

Do not add a service-account JSON key back into this repository.

## Required external security action

If the old `functions/serviceAccountKey.json` was ever a real/active Google Cloud key, revoke/delete that key in Google Cloud IAM. Removing the file from source code does not revoke the credential.

## Important behavior

- Passwords go only to Firebase Authentication. They are not stored in Firestore, Hive, `UserModel`, or `UserGlobal`.
- Shopkeeper product edits preserve server-owned analytics in `generalAttributes` by using dot-path updates internally.
- Product duplication copies only shopkeeper-editable general attributes and resets server-owned discovery categories.
- New shops start with `shopVerified: false`; verification is server/admin-owned.
- Wallet balances, referral earnings, payouts, recharges, analytics counters, and other trusted data remain server-controlled.
