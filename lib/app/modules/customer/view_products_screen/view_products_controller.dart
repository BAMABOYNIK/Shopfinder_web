import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/product_visibility_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_catalog_visibility.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/customer_personalization_service.dart';
import '../../../data/services/discovery_configuration_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/global_categories_service.dart';
import '../../../data/services/product_similarity_service.dart';
import '../customer_widgets/LocationPickerBottomSheet.dart';
import 'product_filter_model.dart';

class ViewProductsController extends GetxController {
  // Services
  final FirestoreService firestore = FirestoreService();
  final GlobalLocationService locationService =
      Get.find<GlobalLocationService>();
  final CustomerPersonalizationService personalization =
      CustomerPersonalizationService.instance;
  final ProductSimilarityService similarity = ProductSimilarityService.instance;
  late final DiscoveryConfigurationService discoveryConfiguration;
  final GlobalCategoriesService? globalCategories =
      Get.isRegistered<GlobalCategoriesService>()
          ? Get.find<GlobalCategoriesService>()
          : null;

  // State
  final RxBool isLoading = true.obs;
  final RxBool isRefreshing = false.obs;

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<ProductModel> allProducts = <ProductModel>[].obs;
  final RxList<ShopModel> allShops = <ShopModel>[].obs;
  final RxList<String> searchSuggestions = <String>[].obs;
  final RxList<String> recentProductIds = <String>[].obs;
  final Rx<PersonalizationProfile> personalizationProfile =
      const PersonalizationProfile.empty().obs;
  final RxBool isCreatingAvailabilityAlert = false.obs;

  // Filters & Search
  final RxBool isSearchActive = false.obs;
  final RxSet<String> selectedCategoryIds = <String>{}.obs;
  final RxString searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  // Additional filters
  final RxBool showPremiumOnly = false.obs;
  final RxBool showInStockOnly = false.obs;
  final RxString sortBy = 'none'.obs;
  final Rx<ProductFilterModel> advancedFilters =
      const ProductFilterModel().obs;

  final Map<String, ShopModel> _shopById = <String, ShopModel>{};
  Timer? _rechargeVisibilityTimer;
  int _rechargeRefreshTicks = 0;
  bool _refreshingRechargeShops = false;
  final Map<String, double?> _distanceByProductId = <String, double?>{};

  // Product backend pagination/cache. A single cursor is shared by all
  // discovery sections so a product document is never downloaded twice while
  // this controller is alive. Sections independently control how many cached
  // matches they expose.
  int get productPageSize =>
      discoveryConfiguration.configuration.value.initialProductLoadLimit;
  static const int maxHomeSectionLoads = 3;

  DocumentSnapshot<Map<String, dynamic>>? _lastProductDocument;
  bool _hasMoreBackendProducts = true;
  bool _productCatalogInitialized = false;
  bool _initialDataLoaded = false;
  final Set<String> _loadedProductIds = <String>{};
  final RxBool isLoadingProductPage = false.obs;
  final RxSet<String> loadingSectionIds = <String>{}.obs;
  final RxMap<String, int> homeVisibleLimits = <String, int>{}.obs;
  final RxMap<String, int> homeLoadCounts = <String, int>{}.obs;

 /* final RxString sortBy =
      'none'.obs; // 'none', 'price_low', 'price_high', 'newest'*/

  @override
  void onInit() {
    super.onInit();
    // Check expiry on a running screen, and pick up newly activated packages.
    // The full product catalogue is NOT re-downloaded by this timer.
    _rechargeVisibilityTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (isClosed) return;
        // Re-evaluate expiry locally each minute without Firestore reads.
        allProducts.refresh();
        if (++_rechargeRefreshTicks % 5 == 0) {
          unawaited(_refreshRechargeShops());
        }
      },
    );
    discoveryConfiguration =
        Get.isRegistered<DiscoveryConfigurationService>()
            ? Get.find<DiscoveryConfigurationService>()
            : Get.put(DiscoveryConfigurationService(), permanent: true);
    unawaited(_initializeConfigurationAndProducts());

    _filters = everAll([
      searchQuery,
      selectedCategoryIds,
      showPremiumOnly,
      showInStockOnly,
      sortBy,
      advancedFilters,
    ], (_) => _applyFilters());

    _location = everAll([
      locationService.latitude,
      locationService.longitude,
      locationService.radius,
    ], (_) {
      clearDistanceCache();
      allProducts.refresh();
    });
  }

  Future<void> _initializeConfigurationAndProducts() async {
    await discoveryConfiguration.init();
    await fetchInitialData();
  }

  void toggleSearch() {
    isSearchActive.value = !isSearchActive.value;
    if (!isSearchActive.value) {
      clearSearch();
    }
  }

  Future<void> fetchInitialData({bool force = false}) async {
    if (_initialDataLoaded && !force) return;

    try {
      isLoading.value = true;

      if (force) {
        _resetProductPagination();
      }

      // Categories are small reference data and can remain cached globally.
      if (globalCategories != null &&
          globalCategories!.isInitialized &&
          globalCategories!.categories.isNotEmpty) {
        categories.assignAll(globalCategories!.categories);
      } else {
        categories.assignAll(await firestore.getAllCategories());
      }

      // Only the first product page is read at startup. Shops are loaded only
      // for products that entered the cache.
      await _loadNextBackendProductPage();
      await _loadPersonalization();
      await _ensureProductsByIds(recentProductIds);
      _initialDataLoaded = true;
    } catch (error) {
      Get.snackbar(
        'Error',
        'Failed to load data: $error',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _resetProductPagination() {
    _lastProductDocument = null;
    _hasMoreBackendProducts = true;
    _productCatalogInitialized = false;
    _loadedProductIds.clear();
    allProducts.clear();
    allShops.clear();
    _shopById.clear();
    _distanceByProductId.clear();
    homeVisibleLimits.clear();
    homeLoadCounts.clear();
  }

  Future<bool> _loadNextBackendProductPage() async {
    if (isLoadingProductPage.value || !_hasMoreBackendProducts) return false;

    isLoadingProductPage.value = true;
    try {
      final page = await firestore.getProductsPage(
        limit: productPageSize,
        startAfter: _lastProductDocument,
      );

      _lastProductDocument = page.lastDocument ?? _lastProductDocument;
      _hasMoreBackendProducts = page.hasMore;
      _productCatalogInitialized = true;

      final added = <ProductModel>[];
      for (final product in page.products) {
        if (product.productId.isEmpty) continue;
        if (_loadedProductIds.add(product.productId)) {
          added.add(product);
        }
      }

      if (added.isNotEmpty) {
        allProducts.addAll(added);
        await _ensureShopsForProducts(added);
        clearDistanceCache();
        allProducts.refresh();
      }

      return added.isNotEmpty;
    } finally {
      isLoadingProductPage.value = false;
    }
  }

  Future<void> _ensureProductsByIds(Iterable<String> productIds) async {
    final missingIds = productIds
        .where((id) => id.trim().isNotEmpty && !_loadedProductIds.contains(id))
        .toSet();
    if (missingIds.isEmpty) return;

    final products = await firestore.getProductsByIds(missingIds);
    final added = <ProductModel>[];
    for (final product in products) {
      if (product.productId.isEmpty) continue;
      if (_loadedProductIds.add(product.productId)) added.add(product);
    }
    if (added.isEmpty) return;

    allProducts.addAll(added);
    await _ensureShopsForProducts(added);
    allProducts.refresh();
  }

  Future<void> _ensureShopsForProducts(Iterable<ProductModel> products) async {
    final missingIds = products
        .map((product) => product.shopId?.trim())
        .whereType<String>()
        .where((id) => id.isNotEmpty && !_shopById.containsKey(id))
        .toSet();

    if (missingIds.isEmpty) return;

    final shops = await firestore.getCustomerShopsByIds(missingIds);
    for (final shop in shops) {
      if (shop.shopId.isEmpty) continue;
      _shopById[shop.shopId] = shop;
      if (!allShops.any((existing) => existing.shopId == shop.shopId)) {
        allShops.add(shop);
      }
    }
  }

  Future<void> _refreshRechargeShops() async {
    if (_refreshingRechargeShops || allProducts.isEmpty || isClosed) return;
    _refreshingRechargeShops = true;
    try {
      final shopIds = allProducts
          .map((p) => p.shopId?.trim() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
      final shops = await firestore.getCustomerShopsByIds(shopIds);
      if (isClosed) return;
      _shopById
        ..clear()
        ..addEntries(shops.map((s) => MapEntry(s.shopId, s)));
      allShops.assignAll(shops);
    } catch (_) {
      // Fail closed for shop status refresh errors, rather than displaying
      // products whose recharge can no longer be verified.
      if (!isClosed) {
        _shopById.clear();
        allShops.clear();
      }
    } finally {
      _refreshingRechargeShops = false;
      if (!isClosed) allProducts.refresh();
    }
  }

  Future<void> refreshData() async {
    isRefreshing.value = true;
    await fetchInitialData(force: true);
    isRefreshing.value = false;
  }

  void _rebuildShopIndex() {
    _shopById.clear();
    for (final shop in allShops) {
      final id = _shopIdOf(shop);
      if (id != null && id.isNotEmpty) {
        _shopById[id] = shop;
      }
    }
  }

  Future<void> _loadPersonalization() async {
    try {
      final values = await Future.wait<dynamic>([
        personalization.loadProfile(),
        personalization.loadRecentProductIds(),
        personalization.loadSearchHistory(),
      ]);
      personalizationProfile.value = values[0] as PersonalizationProfile;
      recentProductIds.assignAll(values[1] as List<String>);
      searchSuggestions.assignAll(values[2] as List<String>);
    } catch (_) {
      // Personalization is optional for guests.
    }
  }

  List<ProductModel> get personalizedProducts {
    final profile = personalizationProfile.value;
    if (!profile.hasSignals) return const [];

    final products = filteredProducts.toList();
    products.sort(
      (a, b) => personalization
          .personalizedScore(b, profile)
          .compareTo(personalization.personalizedScore(a, profile)),
    );
    return products;
  }

  List<ProductModel> get continueBrowsingProducts {
    if (recentProductIds.isEmpty) return const [];

    final byId = <String, ProductModel>{
      for (final product in filteredProducts) _productIdOf(product): product,
    };

    return recentProductIds
        .map((id) => byId[id])
        .whereType<ProductModel>()
        .toList();
  }

  List<ProductModel> get becauseYouViewedProducts {
    final recent = continueBrowsingProducts;
    if (recent.isEmpty) return const [];

    final recentIds = recent.map(_productIdOf).toSet();
    final categoryIds = recent
        .map((product) => product.categoryId)
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();

    final candidates = filteredProducts.where((product) {
      return !recentIds.contains(_productIdOf(product)) &&
          categoryIds.contains(product.categoryId);
    }).toList();

    candidates.sort(
      (a, b) => personalization
          .personalizedScore(b, personalizationProfile.value)
          .compareTo(
            personalization.personalizedScore(
              a,
              personalizationProfile.value,
            ),
          ),
    );

    return candidates;
  }

  List<String> get dynamicSearchSuggestions {
    final query = searchQuery.value.toLowerCase().trim();
    final values = <String>{...searchSuggestions};

    for (final product in filteredProducts) {
      final name = product.productName?.trim();
      if (name != null && name.isNotEmpty) values.add(name);

      final brand = product.generalAttributes?['brand']?.toString().trim();
      if (brand != null && brand.isNotEmpty) values.add(brand);
    }

    final filtered = values.where((value) {
      if (query.isEmpty) return searchSuggestions.contains(value);
      return value.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      final aStarts = a.toLowerCase().startsWith(query);
      final bStarts = b.toLowerCase().startsWith(query);
      if (aStarts != bStarts) return aStarts ? -1 : 1;
      return a.length.compareTo(b.length);
    });

    return filtered.take(8).toList();
  }

  Future<void> submitSearch() async {
    final query = searchQuery.value.trim();
    if (query.length < 2) return;

    // A typed query should search beyond only the first discovery page. Scan a
    // bounded number of backend pages so search quality improves without
    // downloading the whole catalog on every keystroke.
    await _expandCatalogForSearch();

    await personalization.recordSearch(
      query,
      resultCount: filteredProducts.length,
    );

    if (!searchSuggestions.any(
      (item) => item.toLowerCase() == query.toLowerCase(),
    )) {
      searchSuggestions.insert(0, query);
    }
  }

  Future<void> _expandCatalogForSearch() async {
    const targetMatches = 40;
    const maxAdditionalPages = 5;
    var scannedPages = 0;

    while (_hasMoreBackendProducts &&
        filteredProducts.length < targetMatches &&
        scannedPages < maxAdditionalPages) {
      final added = await _loadNextBackendProductPage();
      scannedPages++;
      if (!added && !_hasMoreBackendProducts) break;
    }
  }

  Future<void> createAvailabilityAlert() async {
    final query = searchQuery.value.trim();
    if (query.length < 2 || isCreatingAvailabilityAlert.value) return;

    try {
      isCreatingAvailabilityAlert.value = true;
      await personalization.createNoResultAlert(query);
      Get.snackbar(
        'Alert created',
        'We will notify you when “$query” becomes available.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (error) {
      Get.snackbar(
        'Could not create alert',
        error.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isCreatingAvailabilityAlert.value = false;
    }
  }

  void updateAdvancedFilters(ProductFilterModel filters) {
    advancedFilters.value = filters;
    advancedFilters.refresh();
  }

  void resetAdvancedFilters() {
    advancedFilters.value = const ProductFilterModel();
  }

  ShopModel? shopFor(ProductModel product) {
    final dynamic rawProduct = product;
    String? shopId;

    try {
      shopId = rawProduct.shopId?.toString();
    } catch (_) {
      shopId = product.generalAttributes?['shopId']?.toString();
    }

    if (shopId == null || shopId.isEmpty) return null;
    return _shopById[shopId];
  }

  double? distanceFor(ProductModel product) {
    final productId = _productIdOf(product);
    if (_distanceByProductId.containsKey(productId)) {
      return _distanceByProductId[productId];
    }

    final shop = shopFor(product);
    if (shop == null) return null;

    final address = _shopAddressOf(shop);
    final shopLat = _asDouble(address?['latitude'] ?? address?['lat']);
    final shopLng = _asDouble(
      address?['longitude'] ?? address?['lng'] ?? address?['lon'],
    );
    final userLat = _currentLatitude();
    final userLng = _currentLongitude();

    if (shopLat == null ||
        shopLng == null ||
        userLat == null ||
        userLng == null) {
      _distanceByProductId[productId] = null;
      return null;
    }

    final distance = _haversineKm(userLat, userLng, shopLat, shopLng);
    _distanceByProductId[productId] = distance;
    return distance;
  }

  List<ProductModel> get filteredProducts {
    var products = CustomerCatalogVisibility.filter(allProducts, _shopById);
    final filters = advancedFilters.value;

    // Category filter
    if (selectedCategoryIds.isNotEmpty) {
      products = products
          .where(
            (product) => selectedCategoryIds.contains(product.categoryId),
          )
          .toList();
    }

    // Search: use the same relevance engine as Similar Products Nearby.
    // It understands product name, brand, type-like attributes, category,
    // audience/tags and uses distance only as a small tie-breaker. Shop names
    // are intentionally excluded here because this is a product-only search.
    if (searchQuery.isNotEmpty) {
      final query = searchQuery.value.trim();
      final categoryNameById = <String, String>{
        for (final category in categories)
          if (category.categoryId.isNotEmpty)
            category.categoryId: category.name ?? '',
      };

      products = similarity.rankSearchResults(
        query: query,
        candidates: products,
        shopNameFor: (_) => '',
        categoryNameFor: (product) =>
            categoryNameById[product.categoryId] ?? '',
        distanceKmFor: distanceFor,
      );
    }

    // Premium only (shopkeeper-curated category)
    if (showPremiumOnly.value) {
      products = products.where((p) => p.isPremium).toList();
    }

    if (showInStockOnly.value || filters.inStockOnly) {
      products = products.where(_isInStock).toList();
    }

    products = products.where((product) {
      final attributes = product.generalAttributes ?? <String, dynamic>{};
      final price = _priceOf(product);
      final mrp = _asDouble(attributes['mrp']) ?? 0;

      if (filters.minPrice != null && price < filters.minPrice!) return false;
      if (filters.maxPrice != null && price > filters.maxPrice!) return false;

      final hasOffer = mrp > 0 && price < mrp;
      if (filters.offersOnly && !hasOffer) return false;

      final discountPercent = hasOffer ? ((mrp - price) / mrp) * 100 : 0;
      if (discountPercent < filters.minDiscountPercent) return false;

      if (filters.deliveryOnly && !_supportsDelivery(product)) return false;

      final shop = shopFor(product);
      if (filters.verifiedShopOnly && !_isShopVerified(shop)) return false;
      if (filters.openNowOnly && !_isShopOpen(shop)) return false;

      if (filters.maxDistanceKm != null) {
        final distance = distanceFor(product);
        if (distance == null || distance > filters.maxDistanceKm!) {
          return false;
        }
      }

      if (filters.reaches.isNotEmpty) {
        final reach = _reachOf(product);
        if (!filters.reaches.contains(reach)) return false;
      }

      return true;
    }).toList();

    _sortProducts(products);
    return products;
  }

  void _sortProducts(List<ProductModel> products) {
    switch (sortBy.value) {
      case 'price_low':
        products.sort((a, b) => _priceOf(a).compareTo(_priceOf(b)));
        break;
      case 'price_high':
        products.sort((a, b) => _priceOf(b).compareTo(_priceOf(a)));
        break;
      case 'newest':
        products.sort((a, b) {
          final first = a.createdAt?.toDate() ?? DateTime(1900);
          final second = b.createdAt?.toDate() ?? DateTime(1900);
          return second.compareTo(first);
        });
        break;
      default:
        break;
    }


  }

  // ── Discovery section cache/pagination ───────────────────────────────────

  List<ProductModel> productsForDiscoverySection(String sectionId) {
    switch (sectionId) {
      case 'continue_browsing':
        return continueBrowsingProducts;
      case 'recommended_for_you':
        return personalizedProducts;
      case 'because_you_viewed':
        return becauseYouViewedProducts;
      case 'shop_recommended':
        return productsInShopPlacement('recommended');
      case 'shop_newly_known':
        return productsInShopPlacement('newInArea');
      case 'shop_trending':
        return productsInShopPlacement('trending');
      case 'shop_premium':
        return productsInShopPlacement('premium');
      case 'nearby':
        return _fillGeographicProductSection(
          primary: filteredProducts.where(isNearby).toList(),
          eligibleFallback: filteredProducts,
        );
      case 'offers_nearby':
        final offers = getItemsOnSale();
        return _fillGeographicProductSection(
          primary: offers.where(isNearby).toList(),
          eligibleFallback: offers,
        );
      case 'new_nearby':
        final arrivals = getNewArrivals();
        return _fillGeographicProductSection(
          primary: arrivals.where(isNearby).toList(),
          eligibleFallback: arrivals,
        );
      case 'featured':
        return productsInShopPlacement('premium');
      case 'city':
        return _fillGeographicProductSection(
          primary: productsForReach(ProductReach.city),
          eligibleFallback: filteredProducts,
        );
      case 'state':
        return _fillGeographicProductSection(
          primary: productsForReach(ProductReach.state),
          eligibleFallback: filteredProducts,
        );
      case 'national':
        return _fillGeographicProductSection(
          primary: productsForReach(ProductReach.national),
          eligibleFallback: filteredProducts,
        );
      default:
        return filteredProducts;
    }
  }

  List<ProductModel> _fillGeographicProductSection({
    required List<ProductModel> primary,
    required List<ProductModel> eligibleFallback,
  }) {
    final result = <ProductModel>[];
    final usedIds = <String>{};

    void addUnique(Iterable<ProductModel> candidates) {
      for (final product in candidates) {
        final id = _productIdOf(product);
        if (id.isEmpty || !usedIds.add(id)) continue;
        result.add(product);
      }
    }

    // Keep genuinely local products first, but do not cap the fallback pool.
    // Home pagination decides how many are visible (normally 20, then +20 per
    // Load More). This lets a sparse area grow 2 local products into a full
    // 20/40/60-result feed using farther eligible products without duplicates.
    final localFirst = primary.toList()
      ..sort((a, b) => _distanceSortValue(a).compareTo(_distanceSortValue(b)));
    addUnique(localFirst);

    final fartherEligible = eligibleFallback
        .where((product) => !usedIds.contains(_productIdOf(product)))
        .toList()
      ..sort((a, b) => _distanceSortValue(a).compareTo(_distanceSortValue(b)));

    addUnique(fartherEligible);
    return result;
  }

  double _distanceSortValue(ProductModel product) {
    return distanceFor(product) ?? double.infinity;
  }

  int homeVisibleLimit(String sectionId) =>
      homeVisibleLimits[sectionId] ?? productPageSize;

  int homeLoadCount(String sectionId) => homeLoadCounts[sectionId] ?? 0;

  List<ProductModel> homeProductsForSection(String sectionId) {
    final products = productsForDiscoverySection(sectionId);
    return products.take(homeVisibleLimit(sectionId)).toList();
  }

  bool isSectionLoading(String sectionId) => loadingSectionIds.contains(sectionId);

  bool canLoadMoreSection(String sectionId) {
    final products = productsForDiscoverySection(sectionId);
    final visible = homeVisibleLimit(sectionId);
    return products.length > visible || _hasMoreBackendProducts;
  }

  bool homeSectionShouldShowSeeAll(String sectionId) {
    return homeLoadCount(sectionId) >= maxHomeSectionLoads;
  }

  /// Home: reveal/fetch one production-configured batch, at most three times.
  Future<void> loadMoreHomeSection(String sectionId) async {
    if (homeSectionShouldShowSeeAll(sectionId) || isSectionLoading(sectionId)) {
      return;
    }

    loadingSectionIds.add(sectionId);
    try {
      final currentLimit = homeVisibleLimit(sectionId);
      final target = currentLimit + productPageSize;
      await _ensureSectionProductCount(sectionId, target);
      homeVisibleLimits[sectionId] = target;
      homeLoadCounts[sectionId] = homeLoadCount(sectionId) + 1;
    } finally {
      loadingSectionIds.remove(sectionId);
    }
  }

  /// See-all page: continue in production-configured matching batches until
  /// the backend cursor reaches the end. There is intentionally no 3-load cap.
  Future<void> loadMoreSectionPage(String sectionId) async {
    if (isSectionLoading(sectionId) || !_hasMoreBackendProducts) return;

    loadingSectionIds.add(sectionId);
    try {
      final current = productsForDiscoverySection(sectionId).length;
      await _ensureSectionProductCount(sectionId, current + productPageSize);
    } finally {
      loadingSectionIds.remove(sectionId);
    }
  }

  Future<void> _ensureSectionProductCount(String sectionId, int target) async {
    // Keep advancing the shared backend cursor until this section has enough
    // matching products or the catalog is exhausted. A safety ceiling avoids a
    // single tap monopolising the UI on a huge catalog with very sparse matches.
    var scannedPages = 0;
    const maxPagesPerAction = 25;

    while (productsForDiscoverySection(sectionId).length < target &&
        _hasMoreBackendProducts &&
        scannedPages < maxPagesPerAction) {
      final added = await _loadNextBackendProductPage();
      scannedPages++;
      if (!added && !_hasMoreBackendProducts) break;
    }
  }

  bool get hasMoreBackendProducts => _hasMoreBackendProducts;
  bool get productCatalogInitialized => _productCatalogInitialized;

  // ── Section Getters ─────────────────────────────────────────────────────
  List<ProductModel> getNewArrivals() {
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return filteredProducts.where((product) {
      final date = product.createdAt?.toDate();
      return date != null && date.isAfter(thirtyDaysAgo);
    }).toList();
  }

  /// Products explicitly placed by shopkeepers into one of the package-backed
  /// discovery categories (`recommended`, `newInArea`, `trending`, `premium`).
  List<ProductModel> productsInShopPlacement(String categoryKey) {
    return filteredProducts
        .where((product) => product.hasDiscoveryCategory(categoryKey))
        .toList();
  }

  /// Backward-compatible alias for older callers that expected promoted/special
  /// products. Customer-facing promotion now comes from the `premium` category.
  List<ProductModel> getPromotedProducts() {
    return productsInShopPlacement('premium');
  }

  List<ProductModel> getSpecialDiscountProducts() {
    return filteredProducts.where((product) {
      final mrp = _asDouble(product.generalAttributes?['mrp']) ?? 0;
      final selling = _priceOf(product);
      if (mrp <= 0) return false;
      return selling < mrp && ((mrp - selling) / mrp) > .20;
    }).toList();
  }

  List<ProductModel> getItemsOnSale() {
    return filteredProducts.where((product) {
      final mrp = _asDouble(product.generalAttributes?['mrp']) ?? 0;
      return mrp > 0 && _priceOf(product) < mrp;
    }).toList();
  }


  ProductReach reachFor(ProductModel product) => _reachOf(product);

  bool isNearby(ProductModel product) {
    final distance = distanceFor(product);
    if (distance == null) return false;
    final visibility = ProductVisibilityModel.fromMap(
      product.generalAttributes?['visibility'],
    );
    final allowedRadius = math.min(
      locationService.radius.value,
      visibility.nearbyRadiusKm,
    );
    return distance <= allowedRadius;
  }

  List<ProductModel> productsForReach(ProductReach reach) {
    return filteredProducts
        .where((product) => reachFor(product) == reach)
        .toList();
  }

  // ── Actions ─────────────────────────────────────────────────────────────
  void toggleCategory(String? categoryId) {
    if (categoryId == null) return;
    if (selectedCategoryIds.contains(categoryId)) {
      selectedCategoryIds.remove(categoryId);
    } else {
      selectedCategoryIds.add(categoryId);
    }
  }

  void clearAllCategories() {
    selectedCategoryIds.clear();
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void chooseLocation() {
    Get.to(() => CustomerLocationPickerPage());
  }

  void clearDistanceCache() {
    _distanceByProductId.clear();
  }

  void _applyFilters() {
    allProducts.refresh();
  }

  String _productIdOf(ProductModel product) {
    final dynamic raw = product;
    try {
      return raw.productId?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  String? _shopIdOf(ShopModel shop) {
    final dynamic raw = shop;
    try {
      return raw.shopId?.toString();
    } catch (_) {
      try {
        return raw.id?.toString();
      } catch (_) {
        return null;
      }
    }
  }

  Map<String, dynamic>? _shopAddressOf(ShopModel shop) {
    final dynamic raw = shop;
    try {
      final value = raw.address;
      if (value is Map) return Map<String, dynamic>.from(value);
    } catch (_) {
      return null;
    }
    return null;
  }

  String _shopNameOf(ShopModel? shop) {
    if (shop == null) return '';
    final dynamic raw = shop;
    try {
      return raw.shopName?.toString() ?? '';
    } catch (_) {
      try {
        return raw.name?.toString() ?? '';
      } catch (_) {
        return '';
      }
    }
  }

  bool _isShopVerified(ShopModel? shop) {
    return shop?.shopVerified == true;
  }

  bool _isShopOpen(ShopModel? shop) {
    return shop?.isOpen == true;
  }

  bool _supportsDelivery(ProductModel product) {
    final attributes = product.generalAttributes ?? <String, dynamic>{};
    return attributes['homeDelivery'] == true ||
        attributes['deliveryAvailable'] == true ||
        attributes['delivery'] == true;
  }

  bool _isInStock(ProductModel product) {
    final attributes = product.generalAttributes ?? <String, dynamic>{};
    if (attributes['inStock'] is bool) return attributes['inStock'] == true;

    final quantity = _asDouble(
      attributes['stock'] ?? attributes['stockQuantity'] ?? attributes['quantity'],
    );
    return quantity == null || quantity > 0;
  }

  ProductReach _reachOf(ProductModel product) {
    final attributes = product.generalAttributes ?? <String, dynamic>{};
    dynamic visibility = attributes['visibility'];
    dynamic rawReach;

    if (visibility is Map) {
      rawReach = visibility['reach'] ?? visibility['level'];
    }
    rawReach ??= attributes['visibilityLevel'] ?? attributes['reach'];

    final value = rawReach?.toString().toLowerCase().trim();
    switch (value) {
      case 'city':
        return ProductReach.city;
      case 'state':
        return ProductReach.state;
      case 'national':
        return ProductReach.national;
      case 'nearby':
      default:
        return ProductReach.nearby;
    }
  }

  double _priceOf(ProductModel product) {
    return _asDouble(product.generalAttributes?['sellingPrice']) ?? 0;
  }

  double? _currentLatitude() {
    final dynamic service = locationService;
    try {
      final value = service.latitude;
      return _asDouble(value is Rx ? value.value : value);
    } catch (_) {
      return null;
    }
  }

  double? _currentLongitude() {
    final dynamic service = locationService;
    try {
      final value = service.longitude;
      return _asDouble(value is Rx ? value.value : value);
    } catch (_) {
      return null;
    }
    // Called automatically — can be used for analytics etc.
  }

  double? _asDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  double _haversineKm(
    double latitude1,
    double longitude1,
    double latitude2,
    double longitude2,
  ) {
    const earthRadiusKm = 6371.0;
    final latDelta = _toRadians(latitude2 - latitude1);
    final lngDelta = _toRadians(longitude2 - longitude1);

    final a = math.sin(latDelta / 2) * math.sin(latDelta / 2) +
        math.cos(_toRadians(latitude1)) *
            math.cos(_toRadians(latitude2)) *
            math.sin(lngDelta / 2) *
            math.sin(lngDelta / 2);

    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _toRadians(double degrees) => degrees * math.pi / 180;

  Worker? _filters, _location;
  @override
  void onClose() {
    _filters?.dispose();
    _location?.dispose();
    _rechargeVisibilityTimer?.cancel();
    searchController.dispose();
    super.onClose();
  }
}
