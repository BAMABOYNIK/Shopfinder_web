import '../models/product_model.dart';
import '../models/shop_model.dart';

/// Customer-facing catalogue visibility. Never use this for wishlists,
/// recently viewed, saved shops, or shopkeeper inventory CRUD.
class CustomerCatalogVisibility {
  const CustomerCatalogVisibility._();

  static bool isVisible(
    ProductModel product,
    Map<String, ShopModel> shopsById, {
    DateTime? at,
  }) {
    final shop = shopsById[product.shopId?.trim()];
    return product.isDeleted != true &&
        shop != null &&
        shop.isDeleted != true &&
        shop.hasActiveRechargeAt(at ?? DateTime.now());
  }

  static List<ProductModel> filter(
    Iterable<ProductModel> products,
    Map<String, ShopModel> shopsById, {
    DateTime? at,
  }) {
    final now = at ?? DateTime.now();
    return products
        .where((product) => isVisible(product, shopsById, at: now))
        .toList();
  }
}
