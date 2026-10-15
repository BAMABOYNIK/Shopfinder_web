# Wishlist reliability fix

This revision fixes the customer product-card wishlist flow in the single app.

## Changes

- Product-card heart changes immediately on the first tap (optimistic UI) and rolls back if Firestore rejects the write.
- Product cards refresh wishlist state when Flutter reuses a card State for another product.
- `toggleWishlist` returns the authoritative saved state after the Firestore write.
- The Saved & Recent route uses its binding-provided `CustomerEngagementController` rather than creating a second controller.
- The wishlist controller listens to Firestore wishlist changes, so an already-created/reused screen refreshes after heart taps elsewhere.
- Wishlist, recent items and shop tabs load independently; an unrelated saved-shop/followed-shop error no longer makes the wishlist look empty.
- Product lookup treats the Firestore document ID as the canonical product ID, preventing older/stale `productId` fields from dropping items from the wishlist.

## Runtime check

Run the app on a signed-in account, tap a product heart, then open Profile -> Saved & Recent -> Wishlist. The heart should fill immediately and the item should appear in Wishlist without restarting the app.
