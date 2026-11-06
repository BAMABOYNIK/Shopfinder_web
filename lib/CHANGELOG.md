# Changelog

## Bulkpe automated payouts

- Added server-only Bulkpe payout initiation for approved bank and UPI
  withdrawals.
- Added authenticated callback re-query, ten-minute status reconciliation,
  idempotent wallet settlement, UTR storage, and payout notifications.
- Kept ambiguous/timeout results locked to prevent duplicate transfers.
- Replaced Union-only wording in the active wallet withdrawal sheet.

## Backend

- Replaced manual unverified payout-method saving with provider verification.
- Added encrypted payout storage, masked display values and duplicate
  fingerprints.
- Added beneficiary limit, default selection, soft deletion and replacement.
- Added verification billing logs and wallet-ledger debit entries.
- Required saved verified beneficiaries for withdrawal creation.
- Preserved referral audit, wallet locking, fraud checks and approval decisions.
- Replaced the old FILEHDR/NEFT export with the confirmed Union eBiz
  five-column CSV.
- Added header-aware bank reply parsing and idempotent settlement.
- Added admin beneficiary summary and legacy encryption migration functions.

## Flutter customer app

- Removed multiple commented-out controller/sheet implementations.
- Added saved beneficiary cards, verification status and default indicator.
- Added verify-once, add, delete and set-default actions.
- Prevented manual payout details from being submitted directly with a
  withdrawal.

## Flutter admin panel

- Corrected callable names for approve and reject.
- Added beneficiary and verification metrics.
- Improved CSV generation, UTF-8 reply import and unmatched-count feedback.
- Removed plaintext account-number mapping from the redeem request model.
