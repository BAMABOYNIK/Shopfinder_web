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
  final DiscoverySectionType type;
  final String title;
  final String subtitle;
  final List<ProductModel> products;

  const DiscoverySectionModel({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.products,
  });
}
