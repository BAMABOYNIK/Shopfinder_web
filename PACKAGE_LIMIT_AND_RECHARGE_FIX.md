# Package limit and recharge snapshot fix

## What changed

1. `limitations.All` is now treated as the total product limit for a shop.
2. Every Shop Dashboard **Add Product** entry point checks the active package limit.
3. The Add Product controller checks the limit again before uploading images and creating the product.
4. The All Products header shows usage, for example `All Products (1/200)`.
5. Successful package activation now copies the full package snapshot to the shop:
   - package name and id
   - price and original price
   - duration
   - category limits
   - total product limit
   - exclusive limits
   - range
   - start and expiry dates
   - active status
6. String and integer package values are normalized to integers.
7. The misspelled `exclusives.natinal` field is normalized to `national` while activating.
8. Recharging an active package extends the existing expiry date instead of discarding remaining days.

## Deploy

From the project root:

```bash
firebase deploy --only functions:createRazorpayOrder,functions:razorpayWebhook
```

The activation code runs through `razorpayWebhook`, so deploy that function after replacing the code.

## Existing active subscription documents

The corrected fields are written on the next successful recharge. Existing shop documents created by older code may still show `₹0` and `0 Days`; update them once from their package document or run a new successful test recharge.
