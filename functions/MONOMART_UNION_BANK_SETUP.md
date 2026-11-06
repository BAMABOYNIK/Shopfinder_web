# Monomart — Union Bank manual ₹1 verification and payout batches

## What this admin update does

The **Union Bank ₹1 Verification** section is embedded into the existing **Union Bank Bulk Payouts** screen. It uses **admin-only Firebase callable functions in the Monomart CUSTOMER backend**, not in this admin repository's small `functions/index.js` (which contains unrelated admin notification functions). Deploy the changed **customer functions** from the companion customer project before running the updated admin app.

**IMPORTANT:** No ₹1 payment is initiated by the app or Cloud Function. The administrator downloads a CSV, processes it in the official Union Bank corporate banking portal, and imports bank-confirmed results.

## Initial Firestore switch (after reconciling outstanding Bulkpe transfers)

Set the following fields in `walletSettings/default` (merge them; do not replace other wallet settings):

```json
{
  "verificationProvider": "union_bank_manual",
  "payoutProvider": "union_bank_bulk",
  "verificationFee": 0
}
```

The previously verified beneficiaries stay verified; newly submitted bank accounts are queued with `verified: false`. UPI verification is **not** supported in the new Union Bank workflow. The customer app's existing withdrawal `AbsorbPointer(absorbing: true)` remains in place until you deliberately enable customer withdrawals after tests.

## 1. Create verification files

Admin opens **Union Bank Bulk Payouts → Union Bank ₹1 bank verification** and clicks **Generate ₹1 CSV**. The server selects up to **100 pending bank accounts** per new file (generate again for additional accounts). Each batch gets an immutable ID like `UVB-...-05871` and an independent document:

- `verificationBatches/{batchId}` — filename, 5-digit suffix, template snapshot, SHA-256 checksum, counts, creator and creation time.
- `verificationBatches/{batchId}/entries/{uniqueReference}` — frozen encrypted account snapshot, full unique reference, masked account, IFSC, bank-holder name, user UID and result status.
- `verificationAccountLookup/{uniqueReference}` — admin-only search index associating the last five **account** digits with the precise file and transaction reference.
- `users/{uid}/payoutMethods/{methodId}` — account encrypted, `verified: false`, `verificationStatus: in_batch`, exact `verificationBatchId` and `verificationReference`.

For the example Union eBiz template supplied by the user, generated output uses exactly:

```csv
BeneficiaryName,BeneficiaryAccountNo,BeneficiaryBankIFSCCode,PaymentAmount,Remarks
TEST CUSTOMER,012345678901,YESB0000262,1.00,UVB-example-05871-001
```

The account/IFSC/name above are **illustrative only**, not a real payment instruction. The supplied example CSV containing `PaymentAmount=130.00` was a payout *upload template*, not a ₹1 verification-success report. Do not submit sample data to a real bank.

The app creates **multiple independent files** as pending accounts accumulate; it never mixes entries from files when reconciling.

## 2. Locate the right file

Enter the last **five digits of the generated batch filename**, click search, review the displayed full batch ID, and **explicitly select** the desired file. Multiple files can share the same suffix, so the suffix is only a search aid—not proof of identity and never a permission key.

If you only know the **last five digits of a bank account**, use the separate **Find an account across ALL files** search. It lists *every* matching account and its exact batch/transaction reference. Pick the correct entry using name, masked account, IFSC and full batch. Neither kind of five-digit search ever applies decisions by itself.

After selection, the admin can re-download the **exact original version** of the CSV. The backend checks its SHA-256 checksum. Template changes do not modify older batches.

## 3. Upload the actual Union Bank report

Two modes are supported:

**A. Bank returns an explicit status CSV** (recommended):

```csv
Remarks,Status,UTR,FailureReason
UVB-example-05871-001,SUCCESS,EXAMPLEUTR,
UVB-example-05871-002,FAILED,,Account closed
UVB-example-05871-003,PENDING,,
```

The reference may alternatively be matched by **full account number AND IFSC**, provided it matches **one and only one** entry in the selected batch. Never use only the last five account digits to decide a transfer result.

**B. Bank returns a final file containing only successful ₹1 transfers:** select **Bank file contains successful ₹1 transfers only**. If and only if processing is complete and the bank certifies the report is final, select **Final complete bank report** too. Referenced rows are verified; omitted rows become NOT VERIFIED. Without that final confirmation, omitted rows stay pending. Uploading the original generated CSV is rejected as insufficient evidence.

The server rejects any unmatched/cross-batch reference **before** changing statuses. All decisions, account flags, notifications, batch counters and an import audit are applied in a **single transaction**, so a mixed or contradictory report cannot partially settle a file. Unknown, pending and inconsistent status values do not become verified automatically.

## 4. Add unverified accounts while uploading

Once the exact batch is selected, use **Auto-search this batch**. Search by **last five account digits, account holder name, full transaction reference or IFSC**. Matching rows display the masked account and reference. Click **Add unverified** on the correct row, enter a failure reason, and add multiple entries to the list. Remove mistaken entries before submitting.

The list of manually unverified accounts is included in the same reconciliation call as the bank report, and each change is tracked in the batch's `imports` subcollection. Only rows belonging to the selected batch can be edited. Finalized entries cannot be silently reversed; investigate errors before committing.

On bank success, the payout method becomes `verified: true` with `verificationStatus: bank_transfer_verified`. On failure it remains `verified: false` with `verificationStatus: not_verified`. An in-app notification document is created; the existing FCM trigger can send a push if deployed and the device is registered.

**A successful ₹1 transfer confirms transfer reachability, not legal ownership/KYC or a name match.**

## 5. Future format changes

Use **Change future CSV template** in the same admin panel. Edit the **template version, column order and five column names**. These changes are stored at `walletSettings/default.unionVerificationCsvTemplate`, versioned and recorded in `verificationTemplateChanges`. Newly generated files use the new template. Previously generated files keep their original header/order/version and checksum.

This editor currently supports the five semantic fields `name,account,ifsc,amount,reference`. If Union Bank changes to a totally different record structure (fixed-width TXT, extra mandatory fields, Excel workbook, encryption or headers/footers), the parser/exporter must be extended and tested against a real redacted template before use.

## 6. Payouts

Payouts remain in **payoutBatches/{batchId}**, separate from **verificationBatches/{batchId}**. Union Bank payout CSV follows the uploaded five-column eBiz sample, but carries the **actual withdrawal amount**, not ₹1. The updated backend caps each payout file at 400 rows to stay below Firestore's 500-write batch limit. It rejects a response containing references from any other selected batch and checks all rows before saying the batch is reconciled. The admin page includes a filename/last-five-digit search for recent payout files.

The existing **Mark entire CSV batch paid** button should only be used if Union Bank independently certifies that **every** row in that payout file was paid. For partial payments or failures, import a status-bearing bank reply instead. Never assume a partial bank response means all other rows failed.

## Before enabling the system

1. Reconcile outstanding Bulkpe payouts. Otherwise, older `payoutProvider: bulkpe` requests can still be processed by Bulkpe.
2. Deploy the companion **customer Cloud Functions update**. Use the same Firebase project as Monomart, and do not deploy all functions from the admin-panel functions directory.
3. Update `walletSettings/default` as shown above only after deployment.
4. Test a dummy pending account (without sending real money), separate file generation, suffix search, manual failure, wrong-batch rejection, CSV results, re-import idempotence, re-download checksum and notifications in a Firebase emulator.
5. Verify the actual Union Bank export and bank return formats with your bank. In production, send a small authorized ₹1 test, independently confirm that the bank report is genuinely final, and inspect customer status.
6. Test a small real payout end-to-end, including fee accounting and failure unlock, before removing the customer withdrawal UI block.

The files have passed JavaScript syntax checks and the included CSV format unit test; **they have not been deployed or run against live Firebase/Union Bank**. Financial settlement and account verification require additional integration/security testing.
