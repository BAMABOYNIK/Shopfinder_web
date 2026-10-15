import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/product_visibility_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/customer_personalization_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/global_categories_service.dart';
import '../customer_widgets/LocationPickerBottomSheet.dart';
import 'product_filter_model.dart';

class ViewProductsController extends GetxController {
  // Services
  final FirestoreService firestore = FirestoreService();
  final GlobalLocationService locationService =
      Get.find<GlobalLocationService>();
  final CustomerPersonalizationService personalization =
      CustomerPersonalizationService.instance;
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
  final Map<String, double?> _distanceByProductId = <String, double?>{};
 /* final RxString sortBy =
      'none'.obs; // 'none', 'price_low', 'price_high', 'newest'*/

  @override
  void onInit() {
    super.onInit();
    fetchInitialData();

    everAll([
      searchQuery,
      selectedCategoryIds,
      showPremiumOnly,
      showInStockOnly,
      sortBy,
      advancedFilters,
    ], (_) => _applyFilters());

    everAll([
      locationService.latitude,
      locationService.longitude,
      locationService.radius,
    ], (_) {
      clearDistanceCache();
      allProducts.refresh();
    });
  }

  void toggleSearch() {
    isSearchActive.value = !isSearchActive.value;
    if (!isSearchActive.value) {
      clearSearch();
    }
  }

  Future<void> fetchInitialData() async {
    try {
      isLoading.value = true;

      // Categories
      if (globalCategories != null &&
          globalCategories!.isInitialized &&
          globalCategories!.categories.isNotEmpty) {
        categories.assignAll(globalCategories!.categories);
      } else {
        categories.assignAll(await firestore.getAllCategories());
      }

      final values = await Future.wait<dynamic>([
        firestore.getAllProducts(),
        firestore.getAllShops(),
      ]);

      allProducts.assignAll(values[0] as List<ProductModel>);
      allShops.assignAll(values[1] as List<ShopModel>);
      _rebuildShopIndex();
      _distanceByProductId.clear();

      await _loadPersonalization();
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

  Future<void> refreshData() async {
    isRefreshing.value = true;
    await fetchInitialData();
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
    return products.take(30).toList();
  }

  List<ProductModel> get continueBrowsingProducts {
    if (recentProductIds.isEmpty) return const [];

    final byId = <String, ProductModel>{
      for (final product in filteredProducts) _productIdOf(product): product,
    };

    return recentProductIds
        .map((id) => byId[id])
        .whereType<ProductModel>()
        .take(20)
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

    return candidates.take(24).toList();
  }

  List<String> get dynamicSearchSuggestions {
    final query = searchQuery.value.toLowerCase().trim();
    final values = <String>{...searchSuggestions};

    for (final product in allProducts) {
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
    var products = allProducts.toList();
    final filters = advancedFilters.value;

    // Category filter
    if (selectedCategoryIds.isNotEmpty) {
      products = products
          .where(
            (product) => selectedCategoryIds.contains(product.categoryId),
          )
          .toList();
    }

    // Search
    if (searchQuery.isNotEmpty) {
      final query = searchQuery.value.toLowerCase().trim();
      products = products.where((product) {
        final name = product.productName?.toLowerCase() ?? '';
        final brand = product.generalAttributes?['brand']
                ?.toString()
                .toLowerCase() ??
            '';
        final description = product.generalAttributes?['description']
                ?.toString()
                .toLowerCase() ??
            '';
        final shopName = _shopNameOf(shopFor(product)).toLowerCase();
        final category = categories.firstWhereOrNull(
          (item) => item.categoryId == product.categoryId,
        );
        final categoryName = category?.name?.toLowerCase() ?? '';

        return name.contains(query) ||
            brand.contains(query) ||
            description.contains(query) ||
            shopName.contains(query) ||
            categoryName.contains(query);
      }).toList();
    }

    // Premium only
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

  // ── Section Getters ─────────────────────────────────────────────────────
  List<ProductModel> getNewArrivals() {
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return filteredProducts.where((product) {
      final date = product.createdAt?.toDate();
      return date != null && date.isAfter(thirtyDaysAgo);
    }).toList();
  }

  List<ProductModel> getPromotedProducts() {
    return filteredProducts.where((p) => p.isPremium).toList();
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

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}
