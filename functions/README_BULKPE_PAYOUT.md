> Historical document. This release removes automated Bulkpe payouts. Follow START_HERE.md in the project root.

# ShopFinder Bulkpe payout integration

This integration sends approved ShopFinder withdrawal requests to Bulkpe from
Firebase Cloud Functions. The Flutter app never receives the Bulkpe API key or
unencrypted beneficiary details.

## What is included

- Automatic payout when a withdrawal becomes `approved`.
- Bank payout through IMPS, NEFT, or RTGS.
- UPI payout for verified VPAs up to ₹1,00,000.
- A unique Bulkpe `reference_id` for every withdrawal.
- Sync response handling for `SUCCESS`, `PENDING`, and `FAILED`.
- Authenticated webhook endpoint that re-fetches status from Bulkpe before it
  changes wallet money.
- Scheduled reconciliation every 10 minutes for pending/uncertain payouts.
- Idempotent wallet ledger posting and success/failure notifications.
- Admin callables to start, refresh, and view the Bulkpe balance.

Cashfree Secure ID remains the beneficiary verification provider. Bulkpe is
used only for the payout transfer.

## 1. Set Firebase secrets

From the project root, run:

```powershell
firebase functions:secrets:set BULKPE_API_KEY
firebase functions:secrets:set BULKPE_WEBHOOK_SECRET
firebase functions:secrets:set ACCOUNT_ENCRYPTION_KEY
```

- `BULKPE_API_KEY`: copy it from Bulkpe Dashboard → Settings → Developer
  Controls → Copy API Key.
- `BULKPE_WEBHOOK_SECRET`: create a long random value (at least 32 characters).
- `ACCOUNT_ENCRYPTION_KEY`: enter the same 64-character hexadecimal key that
  encrypted existing `payoutMethods`. Changing it makes existing saved
  beneficiaries unreadable. If there are no existing beneficiaries, create a
  new 32-byte random hexadecimal value and keep it backed up securely.

Never add these values to Dart, JavaScript source, `.env`, or Git.

## 2. Choose Bulkpe in Firestore

Set these fields on `walletSettings/default`:

```text
payoutProvider: "bulkpe"
bulkpeBankPaymentMode: "IMPS"
```

`IMPS` is used by default. The server automatically changes an IMPS transfer
above Bulkpe's ₹5,00,000 IMPS limit to NEFT. If RTGS is configured for an
amount below ₹2,00,000, it safely falls back to IMPS.

Keep the existing withdrawal/security fields on the document, including
`minWithdrawAmount`, `autoPayoutLimit`, `maxWithdrawalsPerMonth`, and payout
charge slabs.

## 3. Test and deploy

```powershell
cd functions
npm ci
npm test
cd ..
firebase deploy --only functions:createWithdrawRequest,functions:savePayoutMethod,functions:adminApproveWithdraw,functions:adminRejectWithdraw,functions:processBulkpeApprovedPayout,functions:bulkpeWebhook,functions:reconcileBulkpePayouts,functions:adminRefreshBulkpePayout,functions:adminStartBulkpePayout,functions:adminFetchBulkpeBalance,functions:sendPushForUserNotification
```

The scheduled reconciliation function requires a Firebase Blaze project and
Cloud Scheduler/Pub/Sub to be enabled.

## 4. Configure the Bulkpe callback

After deployment, Firebase prints the `bulkpeWebhook` HTTPS URL. Append the
same secret entered for `BULKPE_WEBHOOK_SECRET`:

```text
<DEPLOYED_BULKPE_WEBHOOK_URL>?token=<BULKPE_WEBHOOK_SECRET>
```

In Bulkpe Dashboard → Settings → Developer Controls → Webhooks:

- Select **Debit** when payouts use the Bulkpe Virtual Account.
- Select **Current Account** when payouts use a connected current account.
- Paste the complete callback URL, including the `token` query parameter.

Bulkpe's public payout webhook documentation does not define a signature
header. For that reason, the callback body is not trusted as the final result.
The function uses the callback only as a signal and calls Bulkpe's authenticated
Fetch Transaction Status API before completing or failing a wallet request.

## 5. Bulkpe IP settings

Bulkpe recommends IP allowlisting. Cloud Functions does not have a fixed
outbound address by default. If IP allowlisting is enabled in Bulkpe, route the
function through Serverless VPC Access and Cloud NAT with a reserved static IP,
then whitelist that IP in Bulkpe. Otherwise Bulkpe can reject the API call as
coming from a non-whitelisted address.

Bulkpe also documents automatic blocking after repeated bad requests. Set and
verify the API key before submitting live withdrawals.

## Payout status mapping

| ShopFinder status | Meaning | Wallet action |
| --- | --- | --- |
| `approved` | Passed security/admin review | Amount remains locked; trigger starts payout |
| `payout_initiating` | Outbound request claimed | No balance change |
| `payout_processing` | Bulkpe returned `PENDING` | Amount remains locked |
| `payout_uncertain` | Timeout/unknown provider result | Amount remains locked; status is reconciled |
| `payout_manual_review` | Amount/reference/transaction mismatch | Amount remains locked; admin must investigate |
| `completed` | Bulkpe returned authoritative `SUCCESS` | Wallet debit and ledger post once; notification sent |
| `failed` | Bulkpe returned authoritative `FAILED` | Locked amount is released; failure notification sent |

Do not manually change a Bulkpe request from a processing/uncertain state to
`failed` or `approved`. Use `adminRefreshBulkpePayout`. Use
`adminStartBulkpePayout` only when the prior call was definitely rejected
before Bulkpe accepted it (for example, HTTP 401/403).

## Production smoke test

1. Add funds to the Bulkpe account.
2. Verify and save one bank beneficiary or UPI VPA in ShopFinder.
3. Submit the smallest permitted withdrawal.
4. Confirm the request moves from `approved` to `payout_processing` or a final
   state.
5. Confirm `bulkpeTransactionId`, status, and UTR are stored without a plaintext
   account number.
6. Confirm `walletLedger` contains exactly one `bulkpe_withdrawal` debit.
7. Confirm the user receives the in-app/mobile notification.
8. Trigger a test failure and confirm the locked amount returns to available
   balance without reducing `walletBalance`.
