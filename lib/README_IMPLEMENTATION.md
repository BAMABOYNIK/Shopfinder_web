\p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478777777777777777777777777777777777777777777p123478\p8\p8\p8\p8\p8\p8\p8\p8\p8\p8\p8\p8p123478xp123478123478p1234\1234788p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478123478\137824\1p1347\123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478478p123478\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\\p278\3p123478123478p123478p123478p123478p123478bnbp123478p123478p123478bnp123478p123478p123478p123478fp123478gp123478p123478p123478p123478p123478nbp123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478gp123478p123478ep123478p123478p123478p123478p123478123478p123478p123478p123478p123478p123478sp123478dp123478p123478qp123478qp123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478p123478123478.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p12347894.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784\p1234784.\p124784.\p1234784.\p1234784.\p1234784.\p1234784.\234798p1234784.\p1234784.12348\p12384.\78\p12344.\4\p1234784.\1p23.p123478.\p234784.\27894.\p1234784.\p1234784.\p1234784.\p1234784.\p1234784.\p123478mmmmmmmmmmmmmmmmmmmmmmmmmmmmmp1234784.\234944138æṢ§p123478# ShopFinder verified beneficiaries and Union Bank payout patch\p123478p123478
This bundle is built against the two uploaded ShopFinder projects. It replaces
the existing payout implementation; it is not a second parallel payout flow.

## Included changes

- Maximum four active beneficiaries per user (configurable).
- Bank and UPI verification adapter structure with Cashfree as the installed
  adapter.
- One-time verification: an already verified account is reused without another
  verification call or charge.
- Verification fee reservation, capture and release with wallet-ledger records.
- AES-256-GCM encryption for bank account numbers and UPI IDs.
- HMAC fingerprints for duplicate detection without comparing plaintext.
- Delete/replace and set-default beneficiary actions.
- Withdrawals accept only a saved verified beneficiary ID.
- Existing wallet audit, referral-credit validation, monthly limit, fraud score,
  auto-approval and admin review rules remain in the server flow.
- Union eBiz CSV output uses the confirmed columns:

  `BeneficiaryName,BeneficiaryAccountNo,BeneficiaryBankIFSCCode,PaymentAmount,Remarks`

- UTF-8 BOM, CRLF line endings, CSV escaping, 2-decimal amounts and a maximum
  2,000 rows per batch.
- Header-aware reply-file reconciliation with idempotent wallet settlement.
- Admin beneficiary counts, verification fees and failed verification summary.
- Dry-run migration for legacy plaintext payout methods.

## 1. Back up before installation

Create a Git branch and export these Firestore collections before deployment:

- `users`
- `walletLedger`
- `redeemRequests`
- `payoutBatches`
- `walletSettings`

Do not test first in production. Use a Firebase test project or emulator.

## 2. Backend files

From this bundle's `functions/` directory, copy:

| Bundle file | Replace/create in ShopFinder app |
| --- | --- |
| `wallet_withdraw_union_bulk_patch.js` | `functions/wallet_withdraw_union_bulk_patch.js` |
| `payments/security/accountSecurity.js` | `functions/payments/security/accountSecurity.js` |
| `payments/providers/verificationProvider.js` | `functions/payments/providers/verificationProvider.js` |

Do not copy `index_exports_patch.js` over `functions/index.js`. Open both files
and replace only the existing Union payout export block using the block in
`index_exports_patch.js`. This preserves Razorpay, referrals, packages and all
other existing exports.

Remove the old duplicate export:

```js
exports.verifyAndSavePayoutMethod = walletSystem.verifyAndSavePayoutMethod;
```

The app must use only `savePayoutMethod` from the new Union module.

## 3. Configure the encryption key

Generate one 32-byte key:

```bash
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

In the app's `functions` directory, put the result in the Firebase environment
file for the correct project:

```dotenv
ACCOUNT_ENCRYPTION_KEY=PASTE_THE_64_HEX_CHARACTERS_HERE
```

Never commit this value. Add the environment filename to `.gitignore`.

The same key must remain available permanently. Losing or changing it makes
existing encrypted beneficiary data unreadable. Back it up in a secure secret
manager.

The Cashfree configuration already used by the uploaded project is reused:

- `cashfree.client_id`
- `cashfree.client_secret`
- `cashfree.mode` (`sandbox` or `production`)

If you later use iServeU, create a new adapter in
`payments/providers/verificationProvider.js`, test it, and then change
`walletSettings/default.verificationProvider`. Selecting a provider without an
installed adapter intentionally fails closed.

## 4. Wallet settings

Merge these fields into `walletSettings/default`:

```json
{
  "minWithdrawAmount": 100,
  "autoPayoutLimit": 500,
  "maxWithdrawalsPerMonth": 3,
  "maxActiveBeneficiaries": 4,
  "verificationFee": 2,
  "verificationProvider": "cashfree",
  "fraudFreezeScore": 100,
  "reviewScore": 60,
  "unionCsvMaxRows": 2000
}
```

The verification fee is deducted from the existing wallet. If you do not want
to charge users during initial testing, set `verificationFee` to `0`.

## 5. Firestore rules and indexes

Merge `firestore/firestore.rules.patch` into the existing rules. Do not replace
the complete rules file.

Merge the three indexes in `firestore/firestore.indexes.merge.json` into the
project's existing `firestore.indexes.json`, then deploy indexes before testing
the functions:

```bash
firebase deploy --only firestore:indexes
```

## 6. Migrate existing saved payout methods

Deploy the backend first. Call `adminMigrateLegacyPayoutMethods` using an
authenticated admin account:

1. First call with `{"dryRun": true, "limit": 200}`.
2. Review `eligible` and every item in `skipped`. Continue the dry run through
   all pages by passing each returned `nextCursor`.
3. After reviewing the complete dry run, start the real migration again
   **without a cursor** using `{"dryRun": false, "limit": 200}`.
4. When `hasMore` is true, pass the returned `nextCursor` in the next real
   migration request:
   `{"dryRun": false, "limit": 200, "cursor": "RETURNED_PATH"}`.
5. Continue until `hasMore` is false.

The migration encrypts legacy `accountNumber`/`upiId` values and deletes their
plaintext fields. It does not mark an unverified legacy method as verified.

## 7. Flutter customer app files

Copy these two replacement files:

| Bundle file | Existing project path |
| --- | --- |
| `flutter_app/lib/app/modules/customer/wallet_debit/wallet_debit_controller.dart` | `lib/app/modules/customer/wallet_debit/wallet_debit_controller.dart` |
| `flutter_app/lib/app/modules/customer/wallet_debit/wallet_withdraw_sheet.dart` | `lib/app/modules/customer/wallet_debit/wallet_withdraw_sheet.dart` |

Run:

```bash
flutter pub get
dart format lib/app/modules/customer/wallet_debit
flutter analyze
```

The UI can save a verified UPI ID for a future provider, but the current Union
eBiz CSV withdrawal button accepts bank beneficiaries only.

## 8. Admin panel files

Copy these replacements:

| Bundle file | Existing admin project path |
| --- | --- |
| `admin_panel/lib/app/module/bulk_payouts/admin_bulk_payout_controller.dart` | `lib/app/module/bulk_payouts/admin_bulk_payout_controller.dart` |
| `admin_panel/lib/app/module/bulk_payouts/admin_bulk_payout_page.dart` | `lib/app/module/bulk_payouts/admin_bulk_payout_page.dart` |
| `admin_panel/lib/app/data/models/redeem_request_model.dart` | `lib/app/data/models/redeem_request_model.dart` |

The uploaded admin controller called `adminApproveBulkWithdraw` and
`adminRejectBulkWithdraw`, but `functions/index.js` exported
`adminApproveWithdraw` and `adminRejectWithdraw`. This patch makes both sides
use the exported names.

Run:

```bash
flutter pub get
dart format lib/app/module/bulk_payouts lib/app/data/models/redeem_request_model.dart
flutter analyze
```

## 9. Deploy and test in this order

1. Deploy Firestore indexes and wait until all are enabled.
2. Configure the encryption key and Cashfree sandbox credentials.
3. Deploy only the new/changed functions.
4. Run the legacy migration dry run.
5. Verify a sandbox bank beneficiary.
6. Verify that a second submission of the same account returns
   `alreadyVerified: true` and charges ₹0.
7. Add four beneficiaries and confirm the fifth is blocked.
8. Delete one and confirm a replacement can be added.
9. Submit a ₹100 test withdrawal using a verified bank beneficiary.
10. Confirm the amount moves from available to locked exactly once.
11. Approve the request if it is not auto-approved.
12. Generate the CSV and compare it with `sample_files/union_ebiz_sample.csv`.
13. Upload only a bank-approved test file to Union eBiz.
14. Import the bank reply and confirm:
    - success posts one debit and clears the lock;
    - failure returns the locked amount to available;
    - importing the same reply again does not debit twice.

## Important production notes

- Never put account numbers, UPI IDs, API credentials, encryption keys or
  Firebase service-account files in logs or Git.
- Security cleanup removed `functions/serviceAccountKey.json`; keep service-account keys out of the repository and revoke any previously exposed key.
  Remove it from the project and Git history if it contains real credentials;
  deployed Firebase Functions use application-default credentials.
- The uploaded `functions/index.js` also contains hard-coded Razorpay test
  credentials. Move them to protected configuration and rotate them before
  production deployment.
- Bank reply layouts vary. The importer accepts common reference/status/UTR
  header names, but test it with an actual Union Bank reply before production.
- Manual CSV upload is not an API integration. An admin must still upload the
  generated file to Union eBiz and download its reply.
