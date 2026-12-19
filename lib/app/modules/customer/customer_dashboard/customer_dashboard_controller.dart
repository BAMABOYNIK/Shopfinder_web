import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/global_categories_service.dart';
import '../../../data/services/product_similarity_service.dart';
import '../customer_widgets/LocationPickerBottomSheet.dart';
import 'shop_feed_fallback.dart';
import 'shop_feed_pagination.dart';

class CustomerDashboardController extends GetxController {
  final FirestoreService firestore = FirestoreService();
  final ProductSimilarityService similarity = ProductSimilarityService.instance;

  final GlobalCategoriesService globalCategories =
  Get.find<GlobalCategoriesService>();

  final GlobalLocationService locationService =
  Get.find<GlobalLocationService>();

  // Loading states
  final RxBool isLoading = true.obs;
  final RxBool isShopsLoading = false.obs;
  final shopLoadFailed = false.obs;

  // Controls the "Fetching shops..." popup.
  // It becomes false only after the first four shops finish loading.
  final RxBool showFetchingShopsIndicator = true.obs;

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<String> selectedCategoryIds = <String>[].obs;
  final RxList<ShopModel> shops = <ShopModel>[].obs;
  // The shop pool can be large; render only one 20-card page at a time.
  // shops contains the complete eligible pool, filteredShops the visible page(s).
  final RxList<ShopModel> filteredShops = <ShopModel>[].obs;
  final RxInt matchingShopCount = 0.obs;
  final RxBool hasMoreShops = false.obs;
  final RxBool isLoadingMoreShops = false.obs;
  int _visibleShopLimit = ShopFeedPagination.pageSize;
  int _pageRequestGeneration = 0;

  // Only request products for shop cards that have actually been revealed.
  final Set<String> _queuedProductShopIds = <String>{};
  Future<void> _queuedProductLoads = Future<void>.value();

  final RxMap<String, List<ProductModel>> shopProducts =
      <String, List<ProductModel>>{}.obs;
  final Map<String, List<ProductModel>> _searchableShopProducts =
      <String, List<ProductModel>>{};

  final RxSet<String> productLoadingShopIds = <String>{}.obs;

  final _continuations = <String, ProductPage>{};
  Timer? _searchDelay;
  bool _expanding = false;

  // Search
  final RxBool isSearchActive = false.obs;
  final RxString searchQuery = ''.obs;
  final TextEditingController searchController =
  TextEditingController();

  // Shops within the selected radius come first; remaining eligible shops
  // follow by distance. The visible 20-card window is applied afterward.

  // First four shops in the initial page are given priority.
  static const int firstShopBatchSize = 4;

  // Remaining shops load four at a time.
  static const int simultaneousShopRequests = 4;

  // Maximum displayed products for each shop.
  static const int productsPerShopLimit = 9;

  // Products appear progressively.
  static const Duration productRevealDelay =
  Duration(milliseconds: 90);

  // Avoid repeated requests when location values change together.
  static const Duration refreshDebounceDuration =
  Duration(milliseconds: 250);

  int _refreshGeneration = 0;
  Timer? _refreshDebounce;
  Timer? _nextRechargeExpiryTimer;

  late final Worker _locationWorker;
  late final Worker _categoryWorker;
  late final Worker _searchWorker;

  // Prevent duplicate Firestore requests while the first dashboard load is
  // already running. The permanent binding keeps this state during navigation.
  bool _initialDataRequested = false;

  // Greeting state
  final RxString activeGreeting = 'Hello!'.obs;
  final RxBool greetingAnimationCompleted = false.obs;
  final RxInt greetingAnimationCycle = 0.obs;

  @override
  void onInit() {
    super.onInit();
    activeGreeting.value = _greetingForCurrentTime();

    _locationWorker = everAll(
      <RxInterface>[
        locationService.latitude,
        locationService.longitude,
        locationService.radius,
      ],
          (_) => _scheduleShopRefresh(),
    );

    _categoryWorker = ever(
      selectedCategoryIds,
          (_) => _scheduleShopRefresh(),
    );

    _searchWorker = ever(
      searchQuery,
          (_) {
        if(_localOnly&&searchQuery.value.trim().isNotEmpty&&!isShopsLoading.value){
          unawaited(_refreshShops(full:true));
        }
        // A changed search starts again from the first 20 matching shops.
        _visibleShopLimit = ShopFeedPagination.pageSize;
        _pageRequestGeneration++;
        isLoadingMoreShops.value = false;
        _filterShops();
        _scheduleSearchPages();
      },
    );

    searchController.addListener(_onSearchChanged);

    unawaited(fetchInitialData());
  }

  Future<void> fetchInitialData() async {
    if (_initialDataRequested) {
      isLoading.value = false;
      return;
    }

    _initialDataRequested = true;

    try {
      if (globalCategories.isInitialized &&
          globalCategories.categories.isNotEmpty) {
        categories.assignAll(globalCategories.categories);
      }
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to load categories',
      );
    } finally {
      // Dashboard structure becomes visible immediately.
      isLoading.value = false;
    }

    await _refreshShops();
  }

  void _scheduleShopRefresh() {
    _refreshDebounce?.cancel();

    _refreshDebounce = Timer(
      refreshDebounceDuration,
          () => unawaited(_refreshShops()),
    );
  }

 /* Future<void> _refreshShops() async {
    final int generation = ++_refreshGeneration;
    _nextRechargeExpiryTimer?.cancel();

    try {
      isShopsLoading.value = true;
      showFetchingShopsIndicator.value = true;
      isLoadingMoreShops.value = false;
      _pageRequestGeneration++;

      final List<String> categoryIds =
      selectedCategoryIds.toList();

      final List<ShopModel> allShops =
      await firestore.getShopsByCategories(categoryIds);

      if (generation != _refreshGeneration || isClosed) {
        return;
      }

      // Use the customer's fixed 50 km presence check for fallback routing,
      // independent of the radius selected in the location picker. The shop's
      // own shopLevel is the only criterion for the national fallback.
      // Sorting is finished for ALL eligible shops before UI pagination.
      final bool hasLocation = locationService.latitude.value != 0.0 &&
          locationService.longitude.value != 0.0;
      final List<ShopModel> visibleShops = ShopFeedFallback.selectShops(
        shops: allShops,
        distanceKmFor: _shopDistanceKm,
        hasCustomerLocation: hasLocation,
        isWithinSelectedRadius: (ShopModel shop) {
          final coordinates = _shopCoordinates(shop);
          if (coordinates == null) return false;
          return locationService.isWithinRadius(
            coordinates.$1,
            coordinates.$2,
          );
        },
      );

      // Keep the full sorted pool in memory but show at most 20 shop cards.
      _visibleShopLimit = ShopFeedPagination.pageSize;
      _queuedProductShopIds.clear();
      _queuedProductLoads = Future<void>.value();
      shops.assignAll(visibleShops);
      _scheduleNextRechargeExpiry(visibleShops);

      _continuations.clear();
      _searchableShopProducts.clear();
      shopProducts.clear();
      productLoadingShopIds.clear();
      _filterShops();

      // Shop list has loaded. Products continue in the background.
      isShopsLoading.value = false;

      // Only fetch products for the currently rendered shop cards.
      _queueProductLoads(filteredShops.toList(), initialPage: true);
    } catch (_) {
      if (generation == _refreshGeneration && !isClosed) {
        final stillActive = shops
            .where((shop) => shop.hasActiveRecharge)
            .toList(growable: false);

        shops.assignAll(stillActive);

        _filterShops();

        //_scheduleNextRechargeExpiry(stillActive);
        shops.clear();
        _filterShops();
        showFetchingShopsIndicator.value = false;

        Get.snackbar(
          'Error',
          'Failed to update nearby shops',
        );
      }
    } finally {
      if (generation == _refreshGeneration && !isClosed) {
        isShopsLoading.value = false;
      }
    }
  }*/
  bool _localOnly=false;
  Future<void> _refreshShops({bool full=false,int? reveal}) async {
    final int generation = ++_refreshGeneration;
    _nextRechargeExpiryTimer?.cancel();

    try {
      isShopsLoading.value = true;
      shopLoadFailed.value = false;
      showFetchingShopsIndicator.value = true;
      isLoadingMoreShops.value = false;
      _pageRequestGeneration++;

      final categoryIds = selectedCategoryIds.toList();
      const geo=bool.fromEnvironment('GEO_SHOPS');
      final lat=locationService.latitude.value,lon=locationService.longitude.value;
      List<ShopModel>? nearby;
      if(geo&&!full&&searchQuery.value.trim().isEmpty&&lat>=6&&lat<=38&&lon>=67&&lon<=98){
        try{
          final box=await firestore.getShopsByCategories(categoryIds,latitude:lat,longitude:lon);
          final local=box.where((s)=>_shopDistanceKm(s)<=50).toList();
          if(local.length>=ShopFeedPagination.pageSize&&searchQuery.value.trim().isEmpty)nearby=local;
        }on FirebaseException catch(e){debugPrint('Using full shop query: ${e.code}');}
      }
      final allShops=nearby??await firestore.getShopsByCategories(categoryIds);

      if (generation != _refreshGeneration || isClosed) return;

      final hasLocation = locationService.latitude.value != 0.0 &&
          locationService.longitude.value != 0.0;

      final visibleShops = ShopFeedFallback.selectShops(
        shops: allShops,
        distanceKmFor: _shopDistanceKm,
        hasCustomerLocation: hasLocation,
        isWithinSelectedRadius: (ShopModel shop) {
          final coordinates = _shopCoordinates(shop);
          if (coordinates == null) return false;

          return locationService.isWithinRadius(
            coordinates.$1,
            coordinates.$2,
          );
        },
      );

      _localOnly=nearby!=null;
      _visibleShopLimit = reveal??ShopFeedPagination.pageSize;
      _queuedProductShopIds.clear();
      _queuedProductLoads = Future<void>.value();

      shops.assignAll(visibleShops);
      _scheduleNextRechargeExpiry(visibleShops);

      _continuations.clear();
      _searchableShopProducts.clear();
      shopProducts.clear();
      productLoadingShopIds.clear();
      _filterShops();

      isShopsLoading.value = false;
      _queueProductLoads(filteredShops.toList(), initialPage: true);
    } catch (error) {
      if (generation != _refreshGeneration || isClosed) return;

      debugPrint('Dashboard shop load failed: $error');

      // Keep eligible shops from the last successful load.
      final stillActive = shops
          .where((shop) => shop.isDeleted != true && shop.hasActiveRecharge)
          .toList(growable: false);

      shops.assignAll(stillActive);
      _scheduleNextRechargeExpiry(stillActive);
      _filterShops();

      shopLoadFailed.value = stillActive.isEmpty;
      showFetchingShopsIndicator.value = false;

      if (stillActive.isNotEmpty) {
        Get.snackbar(
          'Couldn’t refresh shops',
          'Showing previously loaded shops.',
        );
      }
    } finally {
      if (generation == _refreshGeneration && !isClosed) {
        isShopsLoading.value = false;
      }
    }
  }

  (double, double)? _shopCoordinates(ShopModel shop) {
    final latitude = double.tryParse(
      shop.address?['latitude']?.toString() ??
          shop.address?['lat']?.toString() ??
          '',
    );
    final longitude = double.tryParse(
      shop.address?['longitude']?.toString() ??
          shop.address?['lng']?.toString() ??
          shop.address?['lon']?.toString() ??
          '',
    );
    if (latitude == null || longitude == null) return null;
    return (latitude, longitude);
  }

  double _shopDistanceKm(ShopModel shop) {
    final coordinates = _shopCoordinates(shop);
    if (coordinates == null) return double.infinity;
    return locationService.calculateDistance(coordinates.$1, coordinates.$2);
  }

  void _queueProductLoads(
    List<ShopModel> displayedShops, {
    bool initialPage = false,
  }) {
    final toLoad = displayedShops.where((shop) =>
        shop.shopId.isNotEmpty && _queuedProductShopIds.add(shop.shopId),
    ).toList(growable: false);

    if (toLoad.isEmpty) {
      if (initialPage) showFetchingShopsIndicator.value = false;
      return;
    }

    productLoadingShopIds.addAll(toLoad.map((shop) => shop.shopId));
    final generation = _refreshGeneration;

    // Serialize the requested pages to avoid requesting products for every
    // shop in the database simultaneously. Each page has 4 concurrent reads.
    _queuedProductLoads = _queuedProductLoads.then((_) async {
      if (generation != _refreshGeneration || isClosed) return;
      await _loadProductsInPriorityOrder(
        toLoad,
        generation,
        initialPage: initialPage,
      );
    }).catchError((Object error, StackTrace stackTrace) {
      if (initialPage && generation == _refreshGeneration && !isClosed) {
        showFetchingShopsIndicator.value = false;
      }
    });
  }

  Future<void> _loadProductsInPriorityOrder(
      List<ShopModel> visibleShops,
      int generation, {
      bool initialPage = false,
      }) async {
    final int firstBatchEnd = math.min(
      firstShopBatchSize,
      visibleShops.length,
    );

    final List<ShopModel> firstFourShops =
    visibleShops.sublist(0, firstBatchEnd);

    // First four shops load before removing the indicator.
    await Future.wait<void>(
      firstFourShops.map(
            (ShopModel shop) => _loadShopProducts(
          shop.shopId,
          generation,
        ),
      ),
    );

    if (generation != _refreshGeneration || isClosed) {
      return;
    }

    // Only the very first page controls the dashboard startup indicator.
    if (initialPage) showFetchingShopsIndicator.value = false;

    // Continue loading all remaining shops in background batches.
    for (
    int start = firstBatchEnd;
    start < visibleShops.length;
    start += simultaneousShopRequests
    ) {
      if (generation != _refreshGeneration || isClosed) {
        return;
      }

      final int end = math.min(
        start + simultaneousShopRequests,
        visibleShops.length,
      );

      final List<ShopModel> nextBatch =
      visibleShops.sublist(start, end);

      await Future.wait<void>(
        nextBatch.map(
              (ShopModel shop) => _loadShopProducts(
            shop.shopId,
            generation,
          ),
        ),
      );
    }
  }

  Future<void> _loadShopProducts(
      String shopId,
      int generation,
      ) async {
    try {
      final preview = await firestore.getDashboardPage(
        shopId,
        limit: productsPerShopLimit,
      );
      final downloadedProducts = preview.products;

      if (generation != _refreshGeneration || isClosed) {
        return;
      }

      final List<ProductModel> searchableProducts = downloadedProducts
          .where((product) => product.isDeleted != true)
          .toList(growable: false);
      _searchableShopProducts[shopId] = searchableProducts;
      if (preview.hasMore) {
        _continuations[shopId] = preview;
        _scheduleSearchPages();
      }

      final List<ProductModel> limitedProducts =
      searchableProducts
          .take(productsPerShopLimit)
          .toList(growable: false);

      // Display products one at a time.
      for (
      int index = 0;
      index < limitedProducts.length;
      index++
      ) {
        if (generation != _refreshGeneration || isClosed) {
          return;
        }

        final List<ProductModel> currentProducts =
            shopProducts[shopId] ?? <ProductModel>[];

        shopProducts[shopId] =
        List<ProductModel>.unmodifiable(
          <ProductModel>[
            ...currentProducts,
            limitedProducts[index],
          ],
        );

        // Update product-name search as products arrive.
        if (searchQuery.value.trim().isNotEmpty) {
          _filterShops();
        }

        if (index < limitedProducts.length - 1) {
          await Future<void>.delayed(productRevealDelay);
        }
      }
    } catch (_) {
      if (generation == _refreshGeneration && !isClosed) {
        shopProducts[shopId] = <ProductModel>[];
      }
    } finally {
      if (generation == _refreshGeneration && !isClosed) {
        productLoadingShopIds.remove(shopId);
      }
    }
  }

  // Expand only the shops already revealed by the feed when a customer
  // actually searches. Reuse results across keystrokes and stop on clear.
  void _scheduleSearchPages() {
    _searchDelay?.cancel();
    if (searchQuery.value.trim().isEmpty || _expanding || isClosed) return;
    _searchDelay = Timer(const Duration(milliseconds: 450), () {
      unawaited(_expandSearchPages());
    });
  }

  Future<void> _expandSearchPages() async {
    if (_expanding || isClosed) return;
    _expanding = true;
    final generation = _refreshGeneration;
    final failed = <String>{};
    try {
      while (!isClosed && generation == _refreshGeneration &&
          searchQuery.value.trim().isNotEmpty) {
        final ids = _continuations.keys
            .where((id) => !failed.contains(id))
            .take(simultaneousShopRequests)
            .toList();
        if (ids.isEmpty) break;
        await Future.wait(ids.map((id) async {
          try {
            final page = await firestore.getDashboardPage(
              id,
              limit: 40,
              after: _continuations[id],
            );
            if (isClosed || generation != _refreshGeneration) return;
            _searchableShopProducts[id] = [
              ...?_searchableShopProducts[id],
              ...page.products,
            ];
            _continuations.remove(id);
            if (page.hasMore) _continuations[id] = page;
          } catch (_) {
            failed.add(id);
          }
        }));
        if (generation == _refreshGeneration && !isClosed &&
            searchQuery.value.trim().isNotEmpty) {
          _filterShops();
        }
      }
    } finally {
      _expanding = false;
      if (generation != _refreshGeneration && !isClosed) _scheduleSearchPages();
    }
  }

  void _scheduleNextRechargeExpiry(
      Iterable<ShopModel> currentShops) {

    _nextRechargeExpiryTimer?.cancel();

    final now = DateTime.now();

    DateTime? nextExpiry;

    for (final shop in currentShops) {

      final expiry = shop.packageExpiryDate;

      if (expiry == null || !expiry.isAfter(now)) {
        continue;
      }

      if (nextExpiry == null ||
          expiry.isBefore(nextExpiry)) {
        nextExpiry = expiry;
      }
    }

    if (nextExpiry == null) return;

    _nextRechargeExpiryTimer = Timer(
      nextExpiry.difference(now) +
          const Duration(milliseconds: 1),
          () {
        _filterShops();
        unawaited(_refreshShops());
      },
    );
  }

  void toggleCategory(String categoryId) {
    if (selectedCategoryIds.contains(categoryId)) {
      selectedCategoryIds.remove(categoryId);
    } else {
      selectedCategoryIds.add(categoryId);
    }
  }

  void selectAll() {
    selectedCategoryIds.clear();
  }

  void toggleSearch() {
    isSearchActive.value = !isSearchActive.value;

    if (!isSearchActive.value) {
      clearSearch();
    }
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void _onSearchChanged() {
    searchQuery.value =
        searchController.text.trim();
  }

  // Explicit "Load more" button; append the next 20 without re-fetching shops.
  Future<void> loadMoreShops() async {
    if (isShopsLoading.value || isLoadingMoreShops.value ||
        !hasMoreShops.value) return;
    if(_localOnly&&_visibleShopLimit>=shops.length){
      await _refreshShops(full:true,reveal:_visibleShopLimit+ShopFeedPagination.pageSize);
      return;
    }

    isLoadingMoreShops.value = true;
    final generation = _refreshGeneration;
    final pageRequest = ++_pageRequestGeneration;
    _visibleShopLimit += ShopFeedPagination.pageSize;
    _filterShops();

    try {
      // Cards are displayed immediately; their products load in batches.
      await _queuedProductLoads;
    } finally {
      if (!isClosed && generation == _refreshGeneration &&
          pageRequest == _pageRequestGeneration) {
        isLoadingMoreShops.value = false;
      }
    }
  }

  void _publishMatches(List<ShopModel> matches) {
    matchingShopCount.value = matches.length;
    final visible = ShopFeedPagination.visible(matches, _visibleShopLimit);
    filteredShops.assignAll(visible);
    hasMoreShops.value = _localOnly||visible.length < matches.length;

    // Search may reveal shops that weren't in the previous visible page.
    if (!isShopsLoading.value) {
      _queueProductLoads(visible);
    }
  }

  void _filterShops() {
    final String query = searchQuery.value.trim();
    final activeShops = shops
        .where((shop) => shop.hasActiveRecharge)
        .toList(growable: false);

    if (query.isEmpty) {
      _publishMatches(activeShops);
      return;
    }

    final lowerQuery = query.toLowerCase();
    final categoryNameById = <String, String>{
      for (final category in categories)
        if (category.categoryId.isNotEmpty)
          category.categoryId: category.name ?? '',
    };
    final scoredShops = <MapEntry<ShopModel, double>>[];

    for (final shop in activeShops) {
      final shopName = shop.shopName?.trim() ?? '';
      final city = shop.address?['city']?.toString().trim() ?? '';
      double bestScore = 0;

      final normalizedShopName = shopName.toLowerCase();
      if (normalizedShopName == lowerQuery) {
        bestScore = 110;
      } else if (normalizedShopName.startsWith(lowerQuery)) {
        bestScore = 82;
      } else if (normalizedShopName.contains(lowerQuery)) {
        bestScore = 65;
      }

      final categoryMatch = (shop.shopCategories ?? const []).whereType<Map>().any(
        (category) => (category['categoryName'] ?? category['name'] ?? '')
            .toString().toLowerCase().contains(lowerQuery),
      );
      if (categoryMatch) bestScore = math.max(bestScore, 60.0);

      if (city.toLowerCase().contains(lowerQuery)) {
        bestScore = math.max(bestScore, 35.0);
      }

      final products = _searchableShopProducts[shop.shopId] ??
          shopProducts[shop.shopId] ??
          <ProductModel>[];
      for (final product in products) {
        final productScore = similarity.searchScore(
          product: product,
          query: query,
          shopName: shopName,
          categoryName: categoryNameById[product.categoryId] ?? '',
        );
        bestScore = math.max(bestScore, productScore);
      }

      if (bestScore > 0) {
        scoredShops.add(MapEntry(shop, bestScore));
      }
    }

    scoredShops.sort((a, b) => b.value.compareTo(a.value));
    _publishMatches(scoredShops.map((entry) => entry.key).toList());
  }

  List<ProductModel> displayProductsForShop(ShopModel shop) {
    final displayedProducts = shopProducts[shop.shopId] ?? <ProductModel>[];
    final query = searchQuery.value.trim();
    if (query.isEmpty) return displayedProducts;

    final products = _searchableShopProducts[shop.shopId] ?? displayedProducts;
    if (products.isEmpty) return displayedProducts;

    final categoryNameById = <String, String>{
      for (final category in categories)
        if (category.categoryId.isNotEmpty)
          category.categoryId: category.name ?? '',
    };

    final ranked = similarity.rankSearchResults(
      query: query,
      candidates: products,
      shopNameFor: (_) => shop.shopName ?? '',
      categoryNameFor: (product) =>
          categoryNameById[product.categoryId] ?? '',
    );

    // If the shop itself matched (for example by shop name/city) but none of
    // the currently loaded products did, keep showing the normal shop items.
    return ranked.isEmpty
        ? displayedProducts
        : ranked.take(productsPerShopLimit).toList(growable: false);
  }

  bool isProductLoadingForShop(String shopId) {
    return productLoadingShopIds.contains(shopId);
  }

  void chooseLocation() {
    Get.to(
          () => const CustomerLocationPickerPage(),
    );
  }
  String _greetingForCurrentTime() {
    final int hour = DateTime.now().hour;

    if (hour >= 5 && hour < 12) {
      return 'Good morning';
    }

    if (hour >= 12 && hour < 17) {
      return 'Good afternoon';
    }

    if (hour >= 17 && hour < 22) {
      return 'Good evening';
    }

    return 'Welcome back';
  }

  void completeGreetingAnimation() {
    greetingAnimationCompleted.value = true;
  }

  /// Use this later for festival, birthday or promotional greetings.
  void playGreeting(String message) {
    final String greeting = message.trim();

    if (greeting.isEmpty) {
      return;
    }

    activeGreeting.value = greeting;
    greetingAnimationCompleted.value = false;
    greetingAnimationCycle.value++;
  }

  /// Manually reload shops and products with the currently selected location.
  Future<void> refreshDashboard() async {
    if (isShopsLoading.value ||
        showFetchingShopsIndicator.value) {
      return;
    }

    _refreshDebounce?.cancel();
    try {
      categories.assignAll(await firestore.getAllCategories());
    } catch (_) {
      // Keep the current catalog when refreshing offline.
    }
    await _refreshShops();
  }

  @override
  void onClose() {
    _refreshGeneration++;
    _refreshDebounce?.cancel();

    _searchDelay?.cancel();
    _locationWorker.dispose();
    _categoryWorker.dispose();
    _searchWorker.dispose();
    _nextRechargeExpiryTimer?.cancel();

    searchController
      ..removeListener(_onSearchChanged)
      ..dispose();

    super.onClose();
  }
}
