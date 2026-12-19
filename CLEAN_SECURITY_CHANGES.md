# Clean security integration

This project copy has been integrated so the strict allowlist Firestore rules and the Flutter client agree.

## Password
- Passwords are used only with Firebase Authentication.
- `UserModel`, `UserGlobal`, and Hive no longer store passwords.
- Hive removes legacy saved password keys during initialization.
- Active legacy users automatically call `cleanupMyLegacyPassword` if an old Firestore `password` field is detected.
- For a complete one-time cleanup of inactive legacy accounts, run `npm run cleanup:legacy-passwords` from `functions/` using Application Default Credentials / Cloud Shell.

## User profile and referral privacy
- New `/users/{uid}` documents are server-created with `createUserProfile`.
- Phone uniqueness, username generation, referral validation and referral network lookup no longer require client list access to `/users`.
- Client registration cannot choose `referredByUserId`, `username`, or its own referral code.

## Shop verification
- New shops start with `shopVerified: false`.
- Firestore rules enforce that initial value, and shopkeepers cannot change `shopVerified` later.
- Verification must be performed by trusted admin/server code.

## Product `generalAttributes`
- Shopkeeper edits are expanded to Firestore dot-path updates so analytics counters are preserved.
- Product copies include only shopkeeper-editable general attributes and reset server-owned discovery categories.

## Wallet/referral
- Direct client writes to redeem/wallet collections remain denied.
- The legacy redeem controller now uses `savePayoutMethod` + `createWithdrawRequest`.
- The insecure client-callable referral reward fallback was removed. Rewards are processed only after verified recharge capture by the existing idempotent secure wallet routine.

## Credentials
- `functions/serviceAccountKey.json` was removed and ignored. Revoke the old key in Google Cloud IAM if it was ever active.

## Deploy
1. `flutter pub get`
2. `flutter analyze`
3. `cd functions && npm ci && npm test && cd ..`
4. `firebase deploy --only functions,firestore:rules,firestore:indexes`

## 2026-08-27 logout/Hive compatibility hotfix

- Restored `HiveService.clearCustomer()` and `HiveService.clearShopkeeper()` as safe cache-clearing helpers expected by existing logout controllers.
- These helpers do not persist or restore passwords.
- Logout call sites now await Hive cleanup before navigating to the login screen.
- `clearLoginEmail()` delegates to the same helpers and explicitly removes the remembered email preference.
