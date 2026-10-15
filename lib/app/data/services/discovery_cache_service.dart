import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/shop_model.dart';

/// Small in-memory cache for the discovery screen.
/// It avoids repeated Firestore reads while the user moves between tabs.
/// Data expires automatically and is never used as a permanent source of truth.
class DiscoveryCacheService {
  DiscoveryCacheService._();
  static final DiscoveryCacheService instance = DiscoveryCacheService._();

  static const Duration ttl = Duration(minutes: 7);
  DateTime? _savedAt;
  List<CategoryModel> categories = const [];
  List<ShopModel> shops = const [];
  List<ProductModel> products = const [];
  DocumentSnapshot<Map<String, dynamic>>? productCursor;
  bool hasMoreProducts = true;

  bool get isFresh =>
      _savedAt != null && DateTime.now().difference(_savedAt!) < ttl;

  bool get hasData =>
      categories.isNotEmpty || shops.isNotEmpty || products.isNotEmpty;

  void save({
    required List<CategoryModel> categories,
    required List<ShopModel> shops,
    required List<ProductModel> products,
    DocumentSnapshot<Map<String, dynamic>>? productCursor,
    bool hasMoreProducts = true,
  }) {
    this.categories = List.unmodifiable(categories);
    this.shops = List.unmodifiable(shops);
    this.products = List.unmodifiable(products);
    this.productCursor = productCursor;
    this.hasMoreProducts = hasMoreProducts;
    _savedAt = DateTime.now();
  }

  void clear() {
    categories = const [];
    shops = const [];
    products = const [];
    productCursor = null;
    hasMoreProducts = true;
    _savedAt = null;
  }
}
