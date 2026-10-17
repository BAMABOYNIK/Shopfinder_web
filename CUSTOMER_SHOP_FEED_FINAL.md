# Customer dashboard shop feed — final implementation

This change applies to the primary customer dashboard (`customer_dashboard_controller.dart` and `customer_dashboard_screen.dart`) and supersedes the earlier **minimum eight shop cards** rule described in older location-feed documentation.

## Shop selection priority

1. Retrieve **non-deleted** shop documents from Firestore's `shops` collection, then apply any selected category filters (existing `getShopsByCategories`).
2. **If the customer has a location and any eligible shop is at or within 50 km**: use the normal listing. Display shops within the customer's *selected* radius first, ordered nearest-to-farthest, then every remaining eligible shop nearest-to-farthest.
3. **If no eligible shop exists at or within 50 km**: display **all** eligible shops whose own `shops/{shopId}.shopLevel` is `national`, ordered nearest-to-farthest. Matching is case-insensitive and whitespace is ignored.
4. **If there are no national shops**: display **all** remaining eligible shops of any `shopLevel`, ordered nearest-to-farthest.
5. If there are no eligible shops, show the empty state. An unavailable customer location does **not** trigger national-only fallback.

`shopLevel` is read **only from the shop document**. No `packages` collection lookup, package ID comparison, subscription status, or expiry validation occurs. To classify a shop as national, set `shopLevel: "national"` directly on its `shops/{shopId}` document (e.g. via an authorized admin process). Existing Firestore security rules do not permit shop owners to modify this field.

## Pagination & products

- Sorting and filtering happen against the full eligible shop pool **before** pagination.
- Initially render the first **20** matching shop cards.
- **Load 20 more shops** reveals the next 20 and keeps existing cards on screen. Repeat until the full feed has been displayed; then the button disappears. The last page can contain fewer than 20.
- The dashboard does **not** limit the total number of shops in the normal, national, or nearest fallback.
- For efficiency, product reads are requested only for revealed shop cards. First four shop reads are prioritized; following requests are grouped into batches of four. Existing display limit of nine products per card is retained.
- Search/category/location updates reset the displayed window to the first 20 results. Product-name search is limited to products that have been fetched for revealed shops; a full-server product search is **not** added by this change.

## Files changed

- `lib/app/data/models/shop_model.dart`: optional `shopLevel` field, Firestore mapping, `isNationalShop` getter.
- `lib/app/data/services/shop_global.dart`: preserve `shopLevel` when refreshing an existing in-memory shop model.
- `lib/app/modules/customer/customer_dashboard/shop_feed_fallback.dart`: centralized normal, national, nearest fallback ordering and duplicate suppression.
- `lib/app/modules/customer/customer_dashboard/shop_feed_pagination.dart`: shop pagination window (20 at a time).
- `lib/app/modules/customer/customer_dashboard/customer_dashboard_controller.dart`: integrate selection/pagination and incremental product requests.
- `lib/app/modules/customer/customer_dashboard/customer_dashboard_screen.dart`: display Load More button, visible count, and accurate empty state.
- `test/shop_feed_national_fallback_test.dart`, `test/shop_feed_pagination_test.dart`: regression tests for ranking and 20-card pages.

## Running checks locally

From the Flutter project directory:

```bash
flutter pub get
flutter test test/shop_feed_national_fallback_test.dart test/shop_feed_pagination_test.dart
flutter analyze
flutter run -d chrome
```

The shop-listing pagination is **client-side**: Firestore currently fetches the full eligible set of shop documents to calculate distance and select the correct fallback. Only visible cards' **product** requests are deferred. This is not Firestore query pagination.
