# Customer discovery and saved items — active recharge visibility

This update is applied to the uploaded ShopFinders Flutter project.

## Required customer behavior

- Customer product discovery (All Products, category pages, search, placements,
  recommendations and related products) displays only **non-deleted products**
  owned by **non-deleted shops** with `activePackageId` set, `packageStatus`
  equal to `active`, and `packageExpiryDate` later than the current time.
- Expired, inactive and never-recharged shops do not appear in the public map
  results; the existing customer dashboard already filters shops.
- Wishlist, recently viewed, bookmarked shops and followed shops **are not
  filtered or deleted**. Existing Firebase records remain untouched. They stay
  in the user's Saved & Recent profile tabs.
- Tapping an inactive saved product or shop displays an unavailable message and
  **does not navigate** to details. Named route guards and the shared product
  link entrypoint also block direct access to inactive details.
- Sending a product enquiry or requesting an order rechecks the shop's recharge
  immediately before the request.
- When the shop recharges, its original products become eligible for discovery
  and opening again; no wishlist re-creation is needed.
- Products remain visible to shopkeepers for inventory management regardless
  of public eligibility. Shared low-level `getProductsByIds` and
  `getProductsByShop` methods are intentionally **not** restricted.

## How this works

1. The shared `CustomerCatalogVisibility` predicate checks product status and
   the associated shop's active recharge. Customer list controllers apply it
   before search, category, premium, and discovery filters.
2. Product controllers re-evaluate recharge expiry locally every minute,
   and re-fetch loaded shop status every five minutes while visible. This
   allows reactivation to appear without deleting or re-downloading the full
   product catalogue. Pull-to-refresh also works where supported.
3. Service methods `getCustomerProductsByShop` and
   `getCustomerProductsByCategory` are for customer recommendations only.
   Customer eligibility uses fresh server shop status, not offline cache.
4. `CustomerRechargeGate` checks fresh Firestore shop status when a customer
   navigates to a detail route. The Saved & Recent screen checks BEFORE
   navigating, to preserve the profile list and show a clear message.

## Manual verification checklist

1. Create a shop with products but no active package. Products should not be
   in All Products, categories, suggestions, recommendations or the customer
   map; the shop should be hidden from the main dashboard.
2. Recharge the shop. Refresh discovery pages (or allow the five-minute status
   refresh). Products should become visible and detail screens should open.
3. Save a product to wishlist, view it, bookmark and follow its shop.
4. Expire/deactivate its package. Product discovery should hide its products;
   the wishlist, recent product, saved shop, and followed shop entries should
   **remain** in Saved & Recent. Tapping an inactive entry should not open it.
5. Try a direct product route, a direct shop route, and a product share link:
   inactive detail pages should not show.
6. With a detail page already open, expire the package and try to send an
   enquiry/order request: the submission should be blocked.
7. Recharge again. After refresh, public products and saved-product detail
   navigation should work with the same IDs.
8. Check shopkeeper inventory management still lists all existing products.

## Caveats

- This is *client-side public visibility*, not a replacement for Firestore
  security rules or backend enforcement. Protected server actions should also
  validate recharge status.
- Flutter SDK was not present in the editing environment, so `flutter test`
  and `flutter analyze` still need to run in a local Flutter installation.
- The minute-by-minute expiry check and five-minute status refresh apply to
  the modified product controllers; opening
  an already-rendered detail route is checked at entry and enquiries are
  checked again at submission. Firestore availability is required for fresh
  eligibility checks; failure is treated as unavailable. Saved lists still use
  the unrestricted record fetches and are not removed on such failures.
