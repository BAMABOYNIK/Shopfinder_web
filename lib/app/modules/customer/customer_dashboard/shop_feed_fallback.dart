import '../../../data/models/shop_model.dart';

/// Selects and orders the *entire* eligible dashboard shop feed.
///
/// Firestore has already excluded deleted shops and applied the selected
/// categories. This helper never reads package/subscription documents.
/// The UI separately reveals the resulting feed 20 cards at a time.
class ShopFeedFallback {
  static const double localPresenceRadiusKm = 50.0;

  static bool hasShopWithin50Km(
    Iterable<ShopModel> shops,
    double Function(ShopModel) distanceKmFor,
  ) {
    return shops.any((shop) {
      final distance = distanceKmFor(shop);
      return distance.isFinite && distance <= localPresenceRadiusKm;
    });
  }

  /// Entire feed, in the required priority order:
  /// 1. If a shop is within 50 km: shops within the user-selected radius,
  ///    then all remaining eligible shops, each group nearest-first.
  /// 2. Otherwise, all shops with their own `shopLevel == national`.
  /// 3. If no national shops exist, all eligible shops nearest-first.
  ///
  /// A missing customer location does NOT trigger the national fallback.
  static List<ShopModel> selectShops({
    required Iterable<ShopModel> shops,
    required double Function(ShopModel) distanceKmFor,
    required bool hasCustomerLocation,
    required bool Function(ShopModel) isWithinSelectedRadius,
  }) {
    final candidates = shops.toList(growable: false);
    if (hasCustomerLocation &&
        !hasShopWithin50Km(candidates, distanceKmFor)) {
      return nationalOrNearestShops(candidates, distanceKmFor);
    }

    final inSelectedRadius = candidates.where(isWithinSelectedRadius).toList()
      ..sort((a, b) => distanceKmFor(a).compareTo(distanceKmFor(b)));
    final outsideSelectedRadius =
        candidates.where((shop) => !isWithinSelectedRadius(shop)).toList()
          ..sort((a, b) => distanceKmFor(a).compareTo(distanceKmFor(b)));

    return _uniqueById([...inSelectedRadius, ...outsideSelectedRadius]);
  }

  /// National means the value stored on *this shop*, not its package.
  /// All matching shops are returned, nearest first.
  static List<ShopModel> nationalShops(
    Iterable<ShopModel> shops,
    double Function(ShopModel) distanceKmFor,
  ) {
    final ranked = shops.where((shop) => shop.isNationalShop).toList()
      ..sort((a, b) => distanceKmFor(a).compareTo(distanceKmFor(b)));
    return _uniqueById(ranked);
  }

  /// Returns ALL national shops if there are any; otherwise ALL eligible
  /// shops sorted nearest-first, irrespective of shopLevel. Page size is
  /// applied only by the presentation layer, never here.
  static List<ShopModel> nationalOrNearestShops(
    Iterable<ShopModel> shops,
    double Function(ShopModel) distanceKmFor,
  ) {
    final candidates = shops.toList(growable: false);
    final national = nationalShops(candidates, distanceKmFor);
    if (national.isNotEmpty) return national;

    final nearest = candidates.toList()
      ..sort((a, b) => distanceKmFor(a).compareTo(distanceKmFor(b)));
    return _uniqueById(nearest);
  }

  static List<ShopModel> _uniqueById(Iterable<ShopModel> shops) {
    final used = <String>{};
    return shops
        .where((shop) => shop.shopId.isNotEmpty && used.add(shop.shopId))
        .toList(growable: false);
  }
}
