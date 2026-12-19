import '../../../data/models/product_visibility_model.dart';

class ProductFilterModel {
  final double? minPrice;
  final double? maxPrice;
  final double? maxDistanceKm;
  final int minDiscountPercent;
  final bool inStockOnly;
  final bool openNowOnly;
  final bool verifiedShopOnly;
  final bool deliveryOnly;
  final bool offersOnly;
  final Set<ProductReach> reaches;

  const ProductFilterModel({
    this.minPrice,
    this.maxPrice,
    this.maxDistanceKm,
    this.minDiscountPercent = 0,
    this.inStockOnly = false,
    this.openNowOnly = false,
    this.verifiedShopOnly = false,
    this.deliveryOnly = false,
    this.offersOnly = false,
    this.reaches = const <ProductReach>{},
  });

  bool get isActive =>
      minPrice != null ||
      maxPrice != null ||
      maxDistanceKm != null ||
      minDiscountPercent > 0 ||
      inStockOnly ||
      openNowOnly ||
      verifiedShopOnly ||
      deliveryOnly ||
      offersOnly ||
      reaches.isNotEmpty;

  ProductFilterModel copyWith({
    double? minPrice,
    double? maxPrice,
    double? maxDistanceKm,
    int? minDiscountPercent,
    bool? inStockOnly,
    bool? openNowOnly,
    bool? verifiedShopOnly,
    bool? deliveryOnly,
    bool? offersOnly,
    Set<ProductReach>? reaches,
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
    bool clearMaxDistance = false,
  }) {
    return ProductFilterModel(
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      maxDistanceKm:
          clearMaxDistance ? null : (maxDistanceKm ?? this.maxDistanceKm),
      minDiscountPercent:
          minDiscountPercent ?? this.minDiscountPercent,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      openNowOnly: openNowOnly ?? this.openNowOnly,
      verifiedShopOnly: verifiedShopOnly ?? this.verifiedShopOnly,
      deliveryOnly: deliveryOnly ?? this.deliveryOnly,
      offersOnly: offersOnly ?? this.offersOnly,
      reaches: reaches ?? this.reaches,
    );
  }
}
