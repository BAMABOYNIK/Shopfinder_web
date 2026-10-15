/*import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/global_categories_service.dart';
import '../customer_widgets/LocationPickerBottomSheet.dart';

class CustomerDashboardController extends GetxController {
  final FirestoreService firestore = FirestoreService();
  final GlobalCategoriesService globalCategories =
      Get.find<GlobalCategoriesService>();
  final GlobalLocationService locationService =
      Get.find<GlobalLocationService>();

  // The dashboard shell is displayed immediately. These loaders are only for
  // the specific section that is currently fetching data.
  final RxBool isLoading = true.obs;
  final RxBool isShopsLoading = false.obs;

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<String> selectedCategoryIds = <String>[].obs;
  final RxList<ShopModel> shops = <ShopModel>[].obs;
  final RxList<ShopModel> filteredShops = <ShopModel>[].obs;
  final RxMap<String, List<ProductModel>> shopProducts =
      <String, List<ProductModel>>{}.obs;

  // The screen can use this to show a small product-card shimmer for an
  // individual shop without blocking the rest of the dashboard.
  final RxSet<String> productLoadingShopIds = <String>{}.obs;

  // Search state.
  final RxBool isSearchActive = false.obs;
  final RxString searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  // Only this many products are placed on the dashboard for each shop.
  // Change 9 if your screen/package provides another display limit.
  static const int productsPerShopLimit = 9;

  // Prevents opening too many Firestore requests at the same time.
  static const int simultaneousShopRequests = 4;

  // Small delay makes products appear progressively while keeping scrolling
  // and animations smooth.
  static const Duration productRevealDelay = Duration(milliseconds: 90);
  static const Duration refreshDebounceDuration = Duration(milliseconds: 250);

  int _refreshGeneration = 0;
  Timer? _refreshDebounce;
  late final Worker _locationWorker;
  late final Worker _categoryWorker;
  late final Worker _searchWorker;

  @override
  void onInit() {
    super.onInit();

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
      (_) => _filterShops(),
    );

    searchController.addListener(_onSearchTextChanged);

    // Do not await this from onInit. The first Flutter frame can be rendered
    // while the nearby-shop request continues.
    unawaited(fetchInitialData());
  }

  Future<void> fetchInitialData() async {
    try {
      if (globalCategories.isInitialized &&
          globalCategories.categories.isNotEmpty) {
        categories.assignAll(globalCategories.categories);
      }
    } catch (error) {
      Get.snackbar('Error', 'Failed to load categories');
    } finally {
      // End the full-page loader before fetching shops or products.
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

  Future<void> _refreshShops() async {
    final int generation = ++_refreshGeneration;

    try {
      isShopsLoading.value = true;

      final List<String> categoryIds = selectedCategoryIds.toList();
      final List<ShopModel> allShops =
          await firestore.getShopsByCategories(categoryIds);

      // Ignore an old request if the user changed category/location while it
      // was running.
      if (generation != _refreshGeneration || isClosed) return;

      final List<ShopModel> nearbyShops = allShops.where((ShopModel shop) {
        final double latitude = double.tryParse(
              shop.address?['latitude']?.toString() ?? '',
            ) ??
            0.0;
        final double longitude = double.tryParse(
              shop.address?['longitude']?.toString() ?? '',
            ) ??
            0.0;

        return locationService.isWithinRadius(latitude, longitude);
      }).toList(growable: false);

      // Publish shops immediately. Product requests must never block this.
      shops.assignAll(nearbyShops);
      shopProducts.assignAll(<String, List<ProductModel>>{
        for (final ShopModel shop in nearbyShops)
          shop.shopId: <ProductModel>[],
      });

      productLoadingShopIds
        ..clear()
        ..addAll(nearbyShops.map((ShopModel shop) => shop.shopId));

      _filterShops();
      isShopsLoading.value = false;

      // Load products after shops have already been rendered.
      unawaited(_loadProductsProgressively(nearbyShops, generation));
    } catch (error) {
      if (generation == _refreshGeneration && !isClosed) {
        Get.snackbar('Error', 'Failed to update nearby shops');
      }
    } finally {
      if (generation == _refreshGeneration && !isClosed) {
        isShopsLoading.value = false;
      }
    }
  }

  Future<void> _loadProductsProgressively(
    List<ShopModel> visibleShops,
    int generation,
  ) async {
    // Requests are made in small parallel groups. The first visible shops get
    // their products first; the entire page does not wait for every shop.
    for (int start = 0;
        start < visibleShops.length;
        start += simultaneousShopRequests) {
      if (generation != _refreshGeneration || isClosed) return;

      final int end = math.min(
        start + simultaneousShopRequests,
        visibleShops.length,
      );
      final List<ShopModel> requestGroup = visibleShops.sublist(start, end);

      await Future.wait<void>(
        requestGroup.map(
          (ShopModel shop) =>
              _loadAndRevealShopProducts(shop.shopId, generation),
        ),
      );
    }
  }

  Future<void> _loadAndRevealShopProducts(
    String shopId,
    int generation,
  ) async {
    try {
      // This uses your existing FirestoreService method, so this controller is
      // a single-file replacement and requires no service/model changes.
      final List<ProductModel> downloadedProducts =
          await firestore.getProductsByShop(shopId);

      if (generation != _refreshGeneration || isClosed) return;

      final List<ProductModel> limitedProducts = downloadedProducts
          .take(productsPerShopLimit)
          .toList(growable: false);

      // Publish the first product immediately, then append the remaining
      // products one by one. Every assignment updates only that shop's UI.
      for (int index = 0; index < limitedProducts.length; index++) {
        if (generation != _refreshGeneration || isClosed) return;

        final List<ProductModel> currentProducts =
            shopProducts[shopId] ?? <ProductModel>[];

        shopProducts[shopId] = List<ProductModel>.unmodifiable(
          <ProductModel>[
            ...currentProducts,
            limitedProducts[index],
          ],
        );

        // Product-name search can begin matching as products arrive.
        if (searchQuery.value.trim().isNotEmpty) {
          _filterShops();
        }

        if (index < limitedProducts.length - 1) {
          await Future<void>.delayed(productRevealDelay);
        }
      }
    } catch (_) {
      // A product failure for one shop should not stop the dashboard or the
      // remaining shop requests.
      if (generation == _refreshGeneration && !isClosed) {
        shopProducts[shopId] = <ProductModel>[];
      }
    } finally {
      // An older cancelled request must not change the state of a newer load.
      if (generation == _refreshGeneration && !isClosed) {
        productLoadingShopIds.remove(shopId);
      }
    }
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

  void _onSearchTextChanged() {
    searchQuery.value = searchController.text.trim();
  }

  void _filterShops() {
    final String query = searchQuery.value.trim().toLowerCase();

    if (query.isEmpty) {
      filteredShops.assignAll(shops);
      return;
    }

    filteredShops.assignAll(
      shops.where((ShopModel shop) {
        if (shop.shopName?.toLowerCase().contains(query) == true) {
          return true;
        }

        final String? city =
            shop.address?['city']?.toString().toLowerCase();
        if (city?.contains(query) == true) {
          return true;
        }

        final List<ProductModel> products =
            shopProducts[shop.shopId] ?? <ProductModel>[];

        return products.any(
          (ProductModel product) =>
              product.productName?.toLowerCase().contains(query) == true,
        );
      }),
    );
  }

  bool isProductLoadingForShop(String shopId) {
    return productLoadingShopIds.contains(shopId);
  }

  void chooseLocation() {
    Get.to(() => const CustomerLocationPickerPage());
  }

  @override
  void onClose() {
    // Cancel pending/active refresh results before disposing reactive workers.
    _refreshGeneration++;
    _refreshDebounce?.cancel();

    _locationWorker.dispose();
    _categoryWorker.dispose();
    _searchWorker.dispose();

    searchController
      ..removeListener(_onSearchTextChanged)
      ..dispose();

    super.onClose();
  }
}
*/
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
import '../customer_widgets/LocationPickerBottomSheet.dart';

class CustomerDashboardController extends GetxController {
  final FirestoreService firestore = FirestoreService();

  final GlobalCategoriesService globalCategories =
  Get.find<GlobalCategoriesService>();

  final GlobalLocationService locationService =
  Get.find<GlobalLocationService>();

  // Loading states
  final RxBool isLoading = true.obs;
  final RxBool isShopsLoading = false.obs;

  // Controls the "Fetching shops..." popup.
  // It becomes false only after the first four shops finish loading.
  final RxBool showFetchingShopsIndicator = true.obs;

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<String> selectedCategoryIds = <String>[].obs;
  final RxList<ShopModel> shops = <ShopModel>[].obs;
  final RxList<ShopModel> filteredShops = <ShopModel>[].obs;

  final RxMap<String, List<ProductModel>> shopProducts =
      <String, List<ProductModel>>{}.obs;

  final RxSet<String> productLoadingShopIds = <String>{}.obs;

  // Search
  final RxBool isSearchActive = false.obs;
  final RxString searchQuery = ''.obs;
  final TextEditingController searchController =
  TextEditingController();

  // First four shops are given priority.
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

  late final Worker _locationWorker;
  late final Worker _categoryWorker;
  late final Worker _searchWorker;

  bool _initialDataRequested = false;

  @override
  void onInit() {
    super.onInit();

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
          (_) => _filterShops(),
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

  Future<void> _refreshShops() async {
    final int generation = ++_refreshGeneration;

    try {
      isShopsLoading.value = true;
      showFetchingShopsIndicator.value = true;

      final List<String> categoryIds =
      selectedCategoryIds.toList();

      final List<ShopModel> allShops =
      await firestore.getShopsByCategories(categoryIds);

      if (generation != _refreshGeneration || isClosed) {
        return;
      }

      final List<ShopModel> nearbyShops =
      allShops.where((ShopModel shop) {
        final double latitude = double.tryParse(
          shop.address?['latitude']?.toString() ?? '',
        ) ??
            0.0;

        final double longitude = double.tryParse(
          shop.address?['longitude']?.toString() ?? '',
        ) ??
            0.0;

        return locationService.isWithinRadius(
          latitude,
          longitude,
        );
      }).toList(growable: false);

      // Show shops immediately without waiting for their products.
      shops.assignAll(nearbyShops);

      shopProducts.assignAll(
        <String, List<ProductModel>>{
          for (final ShopModel shop in nearbyShops)
            shop.shopId: <ProductModel>[],
        },
      );

      productLoadingShopIds
        ..clear()
        ..addAll(
          nearbyShops.map(
                (ShopModel shop) => shop.shopId,
          ),
        );

      _filterShops();

      // Shop list has loaded. Products continue in the background.
      isShopsLoading.value = false;

      if (nearbyShops.isEmpty) {
        showFetchingShopsIndicator.value = false;
        return;
      }

      unawaited(
        _loadProductsInPriorityOrder(
          nearbyShops,
          generation,
        ),
      );
    } catch (_) {
      if (generation == _refreshGeneration && !isClosed) {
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
  }

  Future<void> _loadProductsInPriorityOrder(
      List<ShopModel> visibleShops,
      int generation,
      ) async {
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

    // The first four shops are now ready.
    showFetchingShopsIndicator.value = false;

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
      final List<ProductModel> downloadedProducts =
      await firestore.getProductsByShop(shopId);

      if (generation != _refreshGeneration || isClosed) {
        return;
      }

      final List<ProductModel> limitedProducts =
      downloadedProducts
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

  void _filterShops() {
    final String query =
    searchQuery.value.trim().toLowerCase();

    if (query.isEmpty) {
      filteredShops.assignAll(shops);
      return;
    }

    filteredShops.assignAll(
      shops.where((ShopModel shop) {
        final String shopName =
            shop.shopName?.toLowerCase() ?? '';

        if (shopName.contains(query)) {
          return true;
        }

        final String city = shop.address?['city']
            ?.toString()
            .toLowerCase() ??
            '';

        if (city.contains(query)) {
          return true;
        }

        final List<ProductModel> products =
            shopProducts[shop.shopId] ??
                <ProductModel>[];

        return products.any(
              (ProductModel product) {
            final String productName =
                product.productName?.toLowerCase() ?? '';

            return productName.contains(query);
          },
        );
      }),
    );
  }

  bool isProductLoadingForShop(String shopId) {
    return productLoadingShopIds.contains(shopId);
  }

  void chooseLocation() {
    Get.to(
          () => const CustomerLocationPickerPage(),
    );
  }

  @override
  void onClose() {
    _refreshGeneration++;
    _refreshDebounce?.cancel();

    _locationWorker.dispose();
    _categoryWorker.dispose();
    _searchWorker.dispose();

    searchController
      ..removeListener(_onSearchChanged)
      ..dispose();

    super.onClose();
  }
}