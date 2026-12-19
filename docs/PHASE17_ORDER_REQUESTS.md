# Phase 17 — Enquiry-to-Order Requests

Phase 17 converts an accepted product enquiry into a lightweight order request. It intentionally does not collect payment and does not alter Razorpay recharge, wallet, referral, or payout flows.

## Workflow

`new enquiry → accepted → confirmed order → preparing → ready → completed`

Delivery orders may use:

`ready → out_for_delivery → completed`

A shop may cancel before completion. A customer may cancel only while the request is still `confirmed`.

## Firestore

Collection: `orderRequests`

The document ID is the originating enquiry ID, making acceptance idempotent and preventing duplicate orders when the Accept action is retried.

## Next extension

A future commerce phase can add order totals, tax, delivery fees, online payment, inventory reservation, invoices, returns, and refunds without replacing this status workflow.
