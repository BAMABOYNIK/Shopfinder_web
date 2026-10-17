# Customer shop page: discovery sections

The shopkeeper dashboard already assigns products to these Firestore `products.categories` keys through `assignCategoryToProduct`:

- `newInArea` → Newly Known
- `recommended` → Recommended by Shop
- `trending` → Trending in This Shop
- `premium` → Premium

The customer shop details Products tab now reads those same keys and renders one horizontal section for every populated discovery category, followed by a complete **All Products** grid.

Customer-facing premium placement now comes from `products.categories` containing `premium`. The legacy `isSpecialItem` flag is no longer used for discovery display.

`CustomersShopDetailsController._loadProducts()` now loads the complete non-deleted shop catalogue instead of only the newest 10 products. This is necessary so category sections and All Products are complete.
