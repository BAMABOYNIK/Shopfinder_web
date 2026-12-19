import 'dart:async';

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

  StreamSubscription<Set<String>>? _wishlistSubscription;

  @override
  void onInit() {
    super.onInit();

    // Keep an already-open/reused Saved & Recent controller synchronized with
    // heart taps made anywhere else in the app.
    _wishlistSubscription = _engagement.wishlistIds().listen((_) {
      _loadWishlist();
    });

    loadAll();
  }

  @override
  void onClose() {
    _wishlistSubscription?.cancel();
    super.onClose();
  }

  Future<void> loadAll() async {
    isLoading.value = true;
    try {
      // Load each tab independently. A failure in saved/followed shops must not
      // make a perfectly valid wishlist appear empty.
      await Future.wait<void>([
        _loadWishlist().catchError((_) {}),
        _loadRecent().catchError((_) {}),
        _loadShops().catchError((_) {}),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadWishlist() async {
    final wishIds = await _engagement.loadOrderedIds('wishlist', 'addedAt');
    final products = await _firestore.getProductsByIds(wishIds);
    final productMap = {for (final p in products) p.productId: p};

    wishlist.assignAll(
      wishIds.map((id) => productMap[id]).whereType<ProductModel>(),
    );
  }

  Future<void> _loadRecent() async {
    final recentIds = await _engagement.loadOrderedIds('recentViews', 'viewedAt');
    final products = await _firestore.getProductsByIds(recentIds);
    final productMap = {for (final p in products) p.productId: p};

    recentlyViewed.assignAll(
      recentIds.map((id) => productMap[id]).whereType<ProductModel>(),
    );
  }

  Future<void> _loadShops() async {
    final values = await Future.wait<List<String>>([
      _engagement.loadOrderedIds('savedShops', 'savedAt'),
      _engagement.loadOrderedIds('followedShops', 'followedAt'),
    ]);
    final savedIds = values[0];
    final followedIds = values[1];
    final shops = await _firestore.getShopsByIds({...savedIds, ...followedIds});
    final shopMap = {for (final shop in shops) shop.shopId: shop};

    savedShopIds.assignAll(savedIds.toSet());
    followedShopIds.assignAll(followedIds.toSet());
    savedShops.assignAll(
      savedIds.map((id) => shopMap[id]).whereType<ShopModel>(),
    );
    followedShops.assignAll(
      followedIds.map((id) => shopMap[id]).whereType<ShopModel>(),
    );

    final mergedIds = <String>[];
    for (final id in [...followedIds, ...savedIds]) {
      if (!mergedIds.contains(id)) mergedIds.add(id);
    }
    shopsForTab.assignAll(
      mergedIds.map((id) => shopMap[id]).whereType<ShopModel>(),
    );
  }

  bool isSaved(ShopModel shop) => savedShopIds.contains(shop.shopId);
  bool isFollowed(ShopModel shop) => followedShopIds.contains(shop.shopId);

  Future<void> removeWishlist(ProductModel product) async {
    final saved = await _engagement.toggleWishlist(product);
    if (!saved) {
      wishlist.removeWhere((p) => p.productId == product.productId);
    } else {
      await _loadWishlist();
    }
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
