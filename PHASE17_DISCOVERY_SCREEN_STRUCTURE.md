# Phase 17 — Unified Product Discovery Screen Structure

## Customer product discovery

```text
lib/app/modules/customer/
├── view_products_screen/
│   ├── view_products_binding.dart
│   ├── view_products_controller.dart       # products + shops + distance + filters + personalization
│   ├── view_products_screen.dart           # unified homepage/discovery screen
│   ├── product_filter_model.dart            # immutable advanced filter state
│   └── product_filter_sheet.dart            # price/distance/shop/reach filters
│
├── home_product_sections/
│   ├── discovery_section_model.dart         # section types and section data
│   ├── discovery_section_widget.dart        # horizontal clipped-column section
│   └── product_card_v2.dart                 # shared product card
│
├── customer_product_details_screen/
│   ├── customer_product_details_binding.dart
│   ├── customer_product_details_controller.dart
│   └── customer_product_details_screen.dart
│
├── customers_shop_details/
│   ├── customers_shop_details_binding.dart
│   ├── customers_shop_details_controller.dart
│   └── customers_shop_details_screen.dart
│
└── customer_orders/
    └── customer_orders_screen.dart
```

## Product discovery flow

```text
ViewProductsScreen
  ├── location header
  ├── search suggestions
  ├── category chips
  ├── ProductFilterSheet
  └── DiscoverySectionWidget[]
        └── ProductCardV2
              └── customer product details route
```

## Dynamic sections

- Continue Browsing
- Recommended For You
- Because You Viewed
- Products Near You
- Best Offers Near You
- New in Your Area
- Featured by Shop Owners
- Popular in Your City
- State Spotlight
- National Featured

Empty sections are hidden automatically.

## Required Firestore product fields

The code remains backward-compatible. Recommended product fields are:

```text
productId
shopId
categoryId
productName
mainImage
generalAttributes.sellingPrice
generalAttributes.mrp
generalAttributes.inStock
generalAttributes.homeDelivery
generalAttributes.brand
generalAttributes.description
generalAttributes.visibility.level
generalAttributes.visibility.nearbyRadiusKm
```

## Local checks

```powershell
flutter pub get
dart format lib
flutter analyze
flutter run
```
