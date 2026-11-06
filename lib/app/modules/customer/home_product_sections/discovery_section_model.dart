import '../../../data/models/product_model.dart';

enum DiscoverySectionType {
  nearby,
  offers,
  newArrivals,
  trending,
  recommended,
  premium,
  city,
  state,
  national,
}

class DiscoverySectionModel {
  /// Stable identity for pagination/cache. Do not use [type] alone because
  /// multiple recommendation sections share the same type.
  final String id;
  final DiscoverySectionType type;
  final String title;
  final String subtitle;
  final List<ProductModel> products;

  const DiscoverySectionModel({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.products,
  });
}
