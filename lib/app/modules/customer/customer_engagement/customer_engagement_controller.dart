import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show listEquals;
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

  StreamSubscription<List<String>>? _wishlistSubscription;
  StreamSubscription<User?>? _accounts;
  int _session = 0;
  int _revision = 0;
  List<String>? _ordered;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void onInit() {
    super.onInit();
    _accounts = FirebaseAuth.instance.authStateChanges().listen(
      (_) => loadAll(),
    );
  }

  @override
  void onClose() {
    _session++;
    _accounts?.cancel();
    _wishlistSubscription?.cancel();
    super.onClose();
  }

  String? _owner;
  Future<void> loadAll() async {
    final session = ++_session;
    final uid = _uid;
    _wishlistSubscription?.cancel();
    _ordered = null;
    if (_owner != uid) {
      wishlist.clear();
      recentlyViewed.clear();
      savedShops.clear();
      followedShops.clear();
      shopsForTab.clear();
      savedShopIds.clear();
      followedShopIds.clear();
      _owner = uid;
    }
    if (uid == null) {
      isLoading.value = false;
      return;
    }
    isLoading.value = true;
    final first = Completer<void>();
    void ready() {
      if (!first.isCompleted) first.complete();
    }

    _wishlistSubscription = _engagement
        .savedProducts(uid)
        .listen(
          (ids) async {
            if (session != _session || uid != _uid || listEquals(_ordered, ids))
              return;
            final initial = _ordered == null;
            _ordered = ids;
            final revision = ++_revision;
            try {
              final known = <String, ProductModel>{
                if (!initial)
                  for (final p in wishlist) p.productId: p,
              };
              final missing =
                  ids.where((id) => !known.containsKey(id)).toList();
              if (missing.isNotEmpty) {
                final fetched = await _firestore.getProductsByIds(missing);
                for (final p in fetched) {
                  known[p.productId] = p;
                }
              }
              if (session == _session && uid == _uid && revision == _revision) {
                wishlist.assignAll(
                  ids.map((id) => known[id]).whereType<ProductModel>(),
                );
              }
            } catch (_) {
              if (session == _session && revision == _revision) _ordered = null;
            } finally {
              ready();
            }
          },
          onError: (Object error) => ready(),
          onDone: ready,
        );
    try {
      await Future.wait<void>([
        first.future.timeout(const Duration(seconds: 10), onTimeout: () {}),
        _loadRecent(session, uid).catchError((_) {}),
        _loadShops(session, uid).catchError((_) {}),
      ]);
    } finally {
      if (session == _session) isLoading.value = false;
    }
  }

  Future<void> _loadRecent(int session, String uid) async {
    final recentIds = await _engagement.loadOrderedIds(
      'recentViews',
      'viewedAt',
    );
    final products = await _firestore.getProductsByIds(recentIds);
    final productMap = {for (final p in products) p.productId: p};

    if (session != _session || _uid != uid) return;
    recentlyViewed.assignAll(
      recentIds.map((id) => productMap[id]).whereType<ProductModel>(),
    );
  }

  Future<void> _loadShops(int session, String uid) async {
    final values = await Future.wait<List<String>>([
      _engagement.loadOrderedIds('savedShops', 'savedAt'),
      _engagement.loadOrderedIds('followedShops', 'followedAt'),
    ]);
    final savedIds = values[0];
    final followedIds = values[1];
    final shops = await _firestore.getShopsByIds({...savedIds, ...followedIds});
    final shopMap = {for (final shop in shops) shop.shopId: shop};

    if (session != _session || _uid != uid) return;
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
    await _engagement.toggleWishlist(product);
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
