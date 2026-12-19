# Five free products, recharge required afterward

## Behavior

- Each shopkeeper can publish up to **5 current, non-deleted products** before buying a package.
- The dashboard shows `current/5 free`. The sixth Add Product attempt opens a **Product limit reached** dialog with a **View recharge plans** button leading to the existing `PackageSelectionPage`.
- The Add Product form checks the limit again before uploading images; editing an existing product does not consume a new slot.
- A successfully activated **and unexpired** paid package uses the package's positive `limitations.All` allowance (e.g. 200). An inactive, expired, missing, or malformed package does **not** unlock extra products.
- Soft-deleted products do not occupy slots; deleting one product can free a slot. Clients cannot undelete a product directly (which would bypass the quota). Existing products are not removed when a package expires.
- New products and copies use the `createShopProduct` Firebase Callable, which verifies the signed-in shop owner and counts the current products inside a Firestore transaction. Direct client Firestore creates are prohibited, so bypassing the Flutter UI will not bypass the quota.
- Recharge/payment activation is unchanged. Recharge remains on the existing package page; the app doesn't fake a payment or unlock slots based on a client-side flag.

## Required Firebase deployment (deploy both)

```sh
firebase deploy --only functions:createShopProduct,firestore:rules
```

**Deploy the callable before shipping the updated Flutter app.** Changing rules to block direct product creation will break old app versions that still create products directly. Coordinate an app release/deprecation of old clients. For new installs, deploy the backend and rules first.

## Build / testing

```sh
cd functions && node --test test/product_quota_policy.test.js
cd .. && flutter pub get && flutter analyze
```

Test manually using a fresh shop: create five products, try a sixth, follow Recharge, activate a valid plan via the existing secure payment flow, verify the new plan limit, then expire/deactivate it and verify that additional listings are blocked. Try two devices submitting a sixth listing simultaneously and verify that only one new listing can occupy the final slot.

This archive was syntax-checked with `node --check` and its 5 Node quota-policy tests pass. Flutter is not installed in this editing environment, so a Flutter build or live Firebase integration test could not be run.
