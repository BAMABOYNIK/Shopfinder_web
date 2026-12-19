# Product descriptions — web project update

## Existing support and storage

The add/edit product controller already saved descriptions to `generalAttributes['description']` in Firestore. No database schema change is needed. `ProductModel.description` now reads that field, with fallbacks for older record shapes. A blank saved description is treated as absent, and an explicitly cleared description suppresses older fallback values. No descriptions are fabricated or backfilled.

## Web changes

- Add/Edit Product: product description input appears directly beneath Product Name, optional and multiline. The web-compatible `XFileImage` preview implementation is **preserved** (no `dart:io` introduced).
- Product cards: one-line description with ellipsis under the name, before the price. Shown only for products that have a non-empty description. This is wired into the reusable compact, discovery/home, shop-detail, wishlist/recently-viewed, seller dashboard, seller list and admin-management cards.
- Product detail screens: seller product detail view and admin product dialog display the full description.
- Settings: Shop Settings > Product Details & Descriptions opens My Products. The admin product manager supports editing and saving descriptions to Firestore (without replacing other general attributes).
- **Excluded intentionally:** `lib/app/modules/customer/customer_dashboard/widgets/shopcard_productcard.dart` (the product preview inside shop cards).

## Validation / deployment

No live Firestore data is bundled. To add descriptions to existing products, open My Products and edit the product; new products can specify a description on creation. The same `generalAttributes.description` data is shared by the Android/iOS and web clients.

After extracting the project, run `flutter pub get`, `flutter test test/product_description_test.dart`, `flutter analyze`, and `flutter build web` with your local Flutter SDK. These commands could not be run in this environment because Flutter/Dart are not installed. Verify visual layouts at phone and desktop widths, and confirm Firestore permissions for product edits.
