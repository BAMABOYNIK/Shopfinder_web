import 'product_model.dart';
import 'product_visibility_model.dart';
import 'shop_model.dart';

class DiscoverableProduct {
  final ProductModel product;
  final ShopModel shop;
  final double distanceKm;
  final ProductReach matchedReach;

  const DiscoverableProduct({
    required this.product,
    required this.shop,
    required this.distanceKm,
    required this.matchedReach,
  });
}
