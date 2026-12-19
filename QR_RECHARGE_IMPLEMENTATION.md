# Razorpay QR Recharge Implementation

## What was implemented

- Recharge now asks the shop owner to choose between **Pay on this phone** and **Scan QR from another phone**.
- QR recharge uses a Razorpay **single-use**, **fixed-amount** `upi_qr`.
- The QR is created only by Firebase Functions, so the Razorpay Key Secret never reaches Flutter.
- The Flutter QR dialog listens to the recharge document in Firestore and shows two independent states:
  - **Recharge Successful**: Razorpay has captured the payment.
  - **Package Activated**: the package activation transaction has completed.
- Normal Razorpay Checkout is handled by `payment.captured`.
- QR recharge is handled by `qr_code.credited` because QR payments do not have a Razorpay order id.
- Package activation and the recharge `activationStatus=activated` update are committed in the same Firestore transaction so duplicate webhook retries cannot activate/extend the package twice.

## Recharge document states

A new recharge starts with:

```text
status: pending
paymentStatus: pending
activationStatus: pending
```

After Razorpay capture/QR credit:

```text
status: success
paymentStatus: captured
activationStatus: processing
```

This is the **Recharge Successful** state. It does not mean the package is active yet.

After the package transaction commits:

```text
status: success
paymentStatus: captured
activationStatus: activated
activatedAt: <timestamp>
```

Only this is the **Package Activated** state.

## Razorpay setup required

1. Enable/request **QR Codes** for the Razorpay account. Razorpay QR Codes are an on-demand account feature.
2. Configure the existing webhook endpoint to subscribe to both:
   - `payment.captured`
   - `qr_code.credited`
3. Configure server-side credentials. Either use the project's existing Firebase runtime config or environment variables. The included `functions/.env.example` shows the variable names.
4. Do not restore the old hard-coded Razorpay Key Secret. Rotate that old key before production use.

## Modified files

- `lib/app/modules/shop_recharge/recharge_controller.dart`
- `lib/app/modules/shop_recharge/recharge_page.dart` (history now shows recharge and activation as separate badges)
- `functions/index.js`
- `functions/.gitignore`
- `functions/.env.example`

## Important behavior

If QR payment succeeds but package activation temporarily fails, the UI explicitly tells the user not to pay again. Razorpay webhook retries can safely retry activation because the activation transaction is idempotent.
