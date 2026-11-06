# Union Bank Bulk Payout Patch

This patch changes wallet withdrawal from instant Cashfree payout to admin-controlled Union Bank bulk file payout.

## What changes

1. User clicks withdraw.
2. `createWithdrawRequest` runs security checks and stores the result inside `redeemRequests/{id}.securityChecks`.
3. Admin panel shows every request with exact failed checks.
4. Only security-passed `approved` bank-account requests are exported to Union Bank CSV.
5. Admin uploads the bank response CSV/TXT after processing.
6. The import function marks successful requests `completed`, posts wallet debit ledger, and unlocks failed payouts back to the user.

## Wallet settings required

Create/update `walletSettings/default`:

```js
{
  minWithdrawAmount: 100,
  autoPayoutLimit: 500,
  maxWithdrawalsPerMonth: 3,
  fraudFreezeScore: 100,
  reviewScore: 60,
  bulkCorporateId: "YOUR_UNION_CORPORATE_ID",
  bulkDebitAccountNumber: "YOUR_DEBIT_ACCOUNT_NUMBER",
  bulkDebitIfsc: "YOUR_DEBIT_ACCOUNT_IFSC",
  bulkEncryptionRequired: "N"
}
```

## Union Bank CSV format used

The generated CSV follows Union Bank Bulk NEFT/RTGS CSV layout:

Header row:
`FILEHDR,CORPORATE_ID,File_Sequence_Number,Encryption Required,Remarks`

Payment rows:
`Payment Type,Payee IFSC Code,Debit Account Number,Receiver IFSC Code,Beneficiary Account Number,Transaction Currency,Transaction Amount,Transaction Remarks,Beneficiary Customer Name,User Email Id,User Mobile Number`

Confirm the exact file/response format with your Union Bank corporate portal/branch before production because banks can customize formats for corporate IDs.

## Import response format

The importer accepts a simple CSV where each row contains:

`redeemId,status,utr,reason`

It also tries to read status/UTR from later columns if your bank response has more columns.
