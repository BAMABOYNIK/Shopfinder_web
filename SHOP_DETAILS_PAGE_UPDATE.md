# Shop details page update

This project has been updated so the customer shop-details page uses shop data stored in Firestore instead of hard-coded display values.

## Added / connected

- Shop mobile number displayed on the customer shop page and the phone action opens the dialer.
- Shop email displayed and the email action opens the mail app.
- Shop description field added to `ShopModel`.
- Description input added to the Create Shop flow and saved to Firestore as `description`.
- Compatibility fallback reads legacy `shopDescription` when present.
- Banner selection added to the Create Shop Images step (up to 5 banners).
- Selected banners upload through the existing `StorageService.uploadShopBanner` method and save to `banners`.
- Banner parser accepts both URL strings and older banner maps using `imageUrl`.
- First banner is used as the shop cover image; shop gallery/logo are fallbacks.
- Remaining banners are shown in a "Banners & Offers" section.
- Shop gallery images are shown on the customer details page.
- Shop categories, address, weekly timings, verified/open state, description, phone and email are shown from `ShopModel`.
- Google Maps action uses stored latitude/longitude and falls back to the textual address.
- `ShopGlobal` now carries the description field as well.

## Main files changed

- `lib/app/data/models/shop_model.dart`
- `lib/app/data/services/shop_global.dart`
- `lib/app/modules/shopkeeper/create_shop/create_shop_controller.dart`
- `lib/app/modules/shopkeeper/create_shop/create_shop_screen.dart`
- `lib/app/modules/customer/customers_shop_details/customers_shop_details_controller.dart`
- `lib/app/modules/customer/customers_shop_details/customers_shop_details_screen.dart`

## Firestore shop fields used

`shopName`, `subCategory`, `shopPhone`, `email`, `description`, `shopLogo`, `shopImages`, `banners`, `shopCategories`, `address`, `weeklyTiming`, `shopVerified`, `isOpen`.
