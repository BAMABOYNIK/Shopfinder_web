import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_engagement_service.dart';
import '../../../data/services/firestore_service.dart';

class CustomerEngagementController extends GetxController {
  final _engagement = CustomerEngagementService.instance;
  final _firestore = FirestoreService();

  final isLoading = true.obs;
  final wishlist = <ProductModel>[].obs;
  final recentlyViewed = <ProductModel>[].obs;

  // Bookmark and follow are deliberately independent relationships.
  final savedShops = <ShopModel>[].obs;
  final followedShops = <ShopModel>[].obs;
  final shopsForTab = <ShopModel>[].obs;
  final savedShopIds = <String>{}.obs;
  final followedShopIds = <String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadAll();
  }

  Future<void> loadAll() async {
    isLoading.value = true;
    try {
      final values = await Future.wait([
        _firestore.getAllProducts(),
        _firestore.getAllShops(),
        _engagement.loadOrderedIds('wishlist', 'addedAt'),
        _engagement.loadOrderedIds('recentViews', 'viewedAt'),
        _engagement.loadOrderedIds('savedShops', 'savedAt'),
        _engagement.loadOrderedIds('followedShops', 'followedAt'),
      ]);

      final products = values[0] as List<ProductModel>;
      final shops = values[1] as List<ShopModel>;
      final wishIds = values[2] as List<String>;
      final recentIds = values[3] as List<String>;
      final savedIds = values[4] as List<String>;
      final followedIds = values[5] as List<String>;

      final productMap = {for (final p in products) p.productId: p};
      final shopMap = {for (final s in shops) s.shopId: s};

      wishlist.assignAll(wishIds.map((id) => productMap[id]).whereType<ProductModel>());
      recentlyViewed.assignAll(recentIds.map((id) => productMap[id]).whereType<ProductModel>());

      savedShopIds.assignAll(savedIds.toSet());
      followedShopIds.assignAll(followedIds.toSet());
      savedShops.assignAll(savedIds.map((id) => shopMap[id]).whereType<ShopModel>());
      followedShops.assignAll(followedIds.map((id) => shopMap[id]).whereType<ShopModel>());

      // Followed shops first, then bookmark-only shops. A shop appears once even if both.
      final mergedIds = <String>[];
      for (final id in [...followedIds, ...savedIds]) {
        if (!mergedIds.contains(id)) mergedIds.add(id);
      }
      shopsForTab.assignAll(mergedIds.map((id) => shopMap[id]).whereType<ShopModel>());
    } finally {
      isLoading.value = false;
    }
  }

  bool isSaved(ShopModel shop) => savedShopIds.contains(shop.shopId);
  bool isFollowed(ShopModel shop) => followedShopIds.contains(shop.shopId);

  Future<void> removeWishlist(ProductModel product) async {
    await _engagement.toggleWishlist(product);
    wishlist.removeWhere((p) => p.productId == product.productId);
  }

  Future<void> removeSavedShop(ShopModel shop) async {
    await _engagement.toggleSavedShop(shop);
    savedShops.removeWhere((s) => s.shopId == shop.shopId);
    savedShopIds.remove(shop.shopId);
    if (!followedShopIds.contains(shop.shopId)) {
      shopsForTab.removeWhere((s) => s.shopId == shop.shopId);
    }
  }

  Future<void> unfollowShop(ShopModel shop) async {
    final id = shop.shopId;
    if (id.isEmpty) return;
    await _engagement.unfollowShop(id);
    followedShops.removeWhere((s) => s.shopId == id);
    followedShopIds.remove(id);
    if (!savedShopIds.contains(id)) {
      shopsForTab.removeWhere((s) => s.shopId == id);
    }
  }
}
