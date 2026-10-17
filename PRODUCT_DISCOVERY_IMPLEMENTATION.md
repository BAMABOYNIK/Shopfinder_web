# ShopFinder Product Discovery – Implemented Foundation

## Added
- Product visibility model: Nearby, City, State, National.
- Backward compatibility: products without `visibility` default to Nearby / 10 km.
- Shopkeeper reach selector on Add/Edit Product.
- Nearby radius selector (1–50 km).
- Visibility snapshot stores city/state/country from the shop address.
- Customer product loader joins products with shops and filters by customer location.
- Location changes automatically recompute product eligibility and distance.
- Customer sections: Nearby, New, Offers, Featured, City, State, National.

## Firestore product field
```json
"visibility": {
  "level": "nearby",
  "nearbyRadiusKm": 10,
  "city": "Nagpur",
  "state": "Maharashtra",
  "country": "India"
}
```

## Important next enforcement
The UI now stores the requested reach. Before production, enforce package eligibility in a Cloud Function / Firestore transaction so a modified client cannot select State or National without entitlement. Use the shop subscription and package `exclusives` limits as the server source of truth.

## Recommended migration
No immediate migration is required. Existing products use Nearby / 10 km. A one-time migration can later copy shop city/state/country into each existing product for faster queries.

# Phase 2 – Discovery Homepage UI

## Added
- One reusable `DiscoverySectionModel` for all homepage product feeds.
- One reusable `DiscoverySectionWidget` with three products per vertical column.
- Horizontally scrollable columns; approximately two full columns plus a clipped next column remain visible depending on screen width.
- Vertical `PageView` with `viewportFraction: 0.88`, keeping the next discovery section visible at the bottom.
- `ProductCardV2` displaying image, offer, special badge, price, MRP, shop, distance, and stock state.
- Dynamic sections for Nearby, Offers, New Arrivals, Trending, Recommended, Premium, City, State, and National.
- Empty sections are automatically hidden.
- Search and category filtering update every discovery section.
- “See all” opens a draggable two-column product grid.
- Pull-to-refresh and location-change refresh remain connected to the existing controller.

## New files
- `lib/app/modules/customer/home_product_sections/discovery_section_model.dart`
- `lib/app/modules/customer/home_product_sections/discovery_section_widget.dart`
- `lib/app/modules/customer/home_product_sections/product_card_v2.dart`

## Main updated files
- `lib/app/modules/customer/view_products_screen/view_products_controller.dart`
- `lib/app/modules/customer/view_products_screen/view_products_screen.dart`

## Gesture test
1. Open the customer Products tab.
2. Swipe left/right inside a section to reveal the clipped product columns.
3. Swipe up/down outside or between cards to exchange the complete section.
4. Confirm the next section remains partially visible at the bottom.
5. Change location/radius and confirm Nearby, City, and State sections update.
6. Tap “See all” to open the section grid.

# Phase 3 — Search, Filters, Ranking and Incremental Results

## Added

- Search now matches product name, category, shop name, brand and description.
- Advanced filter bottom sheet:
  - Minimum and maximum price
  - Nearby distance: 2/5/10/20 km
  - Minimum discount
  - In stock
  - Shop open now
  - Verified shop
  - Home delivery
  - Offers only
  - Nearby/City/State/National reach
- Sort modes:
  - Recommended (smart ranking)
  - Nearest
  - Newest
  - Price low/high
  - Highest discount
  - Most popular
- Active-filter count and one-tap reset.
- Section result sheets render 20 items first and incrementally add more near the scroll end.

## Smart ranking order

Local relevance remains stronger than promotion. The score considers reach/distance first, then availability, open/verified shop status, discount, activity counts, freshness and listing badges. State and national promotions therefore do not automatically outrank useful nearby products.

## Analytics fields supported

The ranking reads these optional values from `generalAttributes` when present:

- `viewCount`
- `wishlistCount`
- `enquiryCount`
- `deliveryAvailable` or `homeDelivery`
- `stockQuantity` or `inStock`
- `brand`
- `description`

Missing fields safely default to neutral values.

## Server pagination migration

The Phase 3 result UI is cursor-ready because it already consumes incremental pages. For production-scale datasets, replace the current `getAllProducts()` source with section-specific Firestore queries using `limit()` and `startAfterDocument()`. Keep nearby search backed by geohash buckets or a dedicated search index rather than downloading all products.

## Phase 4 – Product detail discovery and price comparison

Added to `customer_product_details_screen`:

- Same-product / close-match comparison across shops.
- Comparison ordering by lowest selling price, then nearest distance.
- Customer savings against the currently opened product.
- Nearby alternatives limited by the customer's selected radius.
- Similar products ranked by category, brand, and price similarity.
- More products from the current seller.
- Shop status, verification, address, delivery, reach, and stock badges.
- Pull-to-refresh for recommendation data.

Matching is intentionally conservative: exact normalized names match first. A same-brand, same-category item is accepted as a close match only when its price is within 35% of the current product. For stronger production matching, add a shared `catalogProductId`, GTIN/EAN/UPC, manufacturer part number, or normalized SKU to product documents.

# Phase 5 — Customer Shop Experience

Added a complete customer-facing shop page:

- Products, Offers, Collections, and About tabs
- Search within the selected shop
- Product filters: All, Featured, Offers, New, and In stock
- Auto-generated collections from product categories
- Offer and featured product collections
- Shop banner carousel, logo, verification badge, open/closed state, distance, and product counts
- Call and Google Maps directions actions
- Shop address, weekly hours, delivery, and pickup information
- Product cards linked to the existing customer product details screen
- Corrected map navigation to use the currently viewed shop coordinates rather than ShopGlobal

## Backward compatibility

No new mandatory Firestore fields are required. Collections are generated from existing `categoryId`, `categories`, `isSpecialItem`, and `generalAttributes` fields. Delivery and pickup messaging is shown only when the related fields exist.

## Local tests

1. Open a shop from a product details page.
2. Confirm banner/logo/header rendering.
3. Search for a product within the shop.
4. Test All, Featured, Offers, New, and In stock chips.
5. Open Collections and select a category.
6. Open Offers and verify discounted products only.
7. Test Call and Directions.
8. Open a product card and return to the shop page.
9. Run `flutter analyze` before merging.


# Phase 6 — Customer Engagement and Retention

Added:

- Firestore-backed wishlist per signed-in customer.
- Wishlist buttons on discovery product cards and product details.
- Recently viewed products recorded when product details open.
- Product `viewCount` and `wishlistCount` analytics increments for ranking.
- Saved shops with a bookmark action on customer shop pages.
- New `Saved & Recent` screen with Wishlist, Recent and Shops tabs.
- Profile entry point under My Activity.
- Backward-compatible snapshots of names/images in user subcollections while full product/shop data continues to come from primary collections.

Firestore paths:

- `users/{uid}/wishlist/{productId}`
- `users/{uid}/recentViews/{productId}`
- `users/{uid}/savedShops/{shopId}`

Security rules should only allow a signed-in user to read/write their own subcollections. Product analytics counters should preferably move to callable Cloud Functions or trusted server aggregation before production abuse protection is enabled.

# Phase 7 – Fulfilment and Product Enquiries

Added customer commerce actions without introducing a full checkout system:

- Stock-aware product CTA: **Request product** or **Ask availability**.
- Call and WhatsApp shortcuts from product details.
- Home delivery, store pickup, or contact-shop selection.
- Quantity and optional message fields.
- Firestore enquiry records in `productEnquiries/{enquiryId}`.
- Product `generalAttributes.enquiryCount` increment for discovery ranking.

## Enquiry document

```text
productEnquiries/{enquiryId}
  userUid
  shopId
  shopOwnerId
  productId
  productName
  productImage
  quantity
  fulfilmentMethod   // delivery | pickup | contact
  message
  status             // new
  createdAt
  updatedAt
```

Before production, add Firestore rules so customers can create only enquiries with their own `userUid`, while shop owners can read/update enquiries only for their own shops.

## Phase 8 — Product enquiry workflow

Phase 8 adds the operational workflow for Phase 7 enquiries:

- Shopkeeper enquiry inbox with status filters.
- Status transitions: new, contacted, accepted, unavailable, completed.
- Optional shop reply saved on the enquiry.
- Customer status tracking under Saved & Recent -> Enquiries.
- Firestore notification created after every shopkeeper status update.
- Ownership check before a shopkeeper can update an enquiry.
- Composite index definitions in `firestore/firestore.indexes.phase8.json`.

For stronger production security, deploy Firestore rules that allow updates only when `request.auth.uid == resource.data.shopOwnerId` and prevent customers from changing shop response/status fields.

## Phase 9 — Enquiry insights and conversion analytics

Phase 9 adds a shopkeeper analytics screen for product enquiries. It derives all metrics from `productEnquiries`, including total/new enquiries, response rate, average first-response time, accepted/completed counts, conversion funnel, fulfilment preference, and top requested products.

The first `respondedAt` value is now preserved. Later status updates change `updatedAt` but do not overwrite the response-time baseline. Legacy enquiry documents without `respondedAt` remain supported and are omitted only from the average response-time calculation.

## Phase 10 — production hardening

- Product discovery now uses Firestore cursor pages of 60 documents instead of `getAllProducts()`.
- Additional pages load when the user approaches the end of the vertical discovery feed.
- A seven-minute in-memory cache prevents repeated reads when switching screens.
- Pull-to-refresh invalidates the cache.
- Product engagement counters moved to the authenticated `updateProductEngagement` Cloud Function.
- Counters are clamped at zero and clients can only request a delta of -1 or +1.

The current pagination orders by Firestore document ID so it requires no custom index. For a future server-ranked feed, materialize a `discoveryScore` and query by reach/location partitions with composite indexes.

## Phase 11 — Admin-controlled discovery homepage

Configuration document: `appSettings/productDiscovery`.

It controls section enablement, ordering, product limits, city/state/national reach switches, and ranking weights. Customers receive updates from a Firestore snapshot listener, so most homepage changes do not require an app release.

Admin route: `/discovery_configuration`. Protect navigation and Firestore writes with the Firebase custom claim `admin: true`.

---

# Phase 15 – Explainable Personalization

Phase 15 adds personalization without requiring an external AI provider.

## Signals and weights

- Product view: +5
- Wishlist: +20
- Enquiry: +40

Signals are accumulated by category, brand and price band in:

```text
users/{uid}/personalization/profile
```

Raw customer-owned behavior events are stored in:

```text
users/{uid}/behaviorEvents/{eventId}
```

## Customer sections

- Continue Browsing
- Recommended For You
- Because You Viewed

These sections are hidden for guests and users without sufficient behavior data, so the existing discovery feed remains the fallback.

## Search personalization

Submitted searches are stored in:

```text
users/{uid}/searchHistory/{normalizedQuery}
```

Search suggestions combine recent searches, product names and product brands.

No-result searches can create an availability watch in:

```text
users/{uid}/availabilityAlerts/{normalizedQuery}
```

A later Cloud Function or scheduled job should match newly published products against active alerts and create push notifications. Phase 15 creates and manages the customer-side watch records but does not send those future notifications by itself.

## Privacy and safety

The profile stores category/brand/price preference scores rather than sensitive personal attributes. Customers should eventually receive controls to clear personalization history and disable personalized recommendations.

## Phase 17 — Enquiry-to-order workflow

Accepted product enquiries now create idempotent `orderRequests` records. Shopkeepers can manage fulfilment status, customers can track progress and cancel only before preparation, and each status change creates a customer notification. Payment collection is intentionally not part of this phase.
