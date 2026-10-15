import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/global_categories_service.dart';
import '../customer_widgets/LocationPickerBottomSheet.dart'; // or correct path

class CustomerDashboardController2 extends GetxController {
  final FirestoreService firestore = FirestoreService();
  final GlobalCategoriesService globalCategories =
      Get.find<GlobalCategoriesService>();
  final GlobalLocationService locationService =
      Get.find<GlobalLocationService>();

  // Loading states
  final RxBool isLoading = true.obs; // Full page initial loading
  final RxBool isShopsLoading = false.obs; // Only shops section loading

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<String> selectedCategoryIds = <String>[].obs;
  final RxList<ShopModel> shops = <ShopModel>[].obs;
  final RxMap<String, List<ProductModel>> shopProducts =
      <String, List<ProductModel>>{}.obs;
  final RxList<ShopModel> filteredShops = <ShopModel>[].obs;

  // Search
  final RxBool isSearchActive = false.obs;
  final RxString searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    fetchInitialData();

    // React to location/radius changes
    everAll([
      locationService.latitude,
      locationService.longitude,
      locationService.radius,
    ], (_) => _refreshShops());

    // Category changes → refresh only shops
    ever(selectedCategoryIds, (_) => _refreshShops());

    // Shops or search changes → filter
    ever(shops, (_) => _filterShops());
    ever(searchQuery, (_) => _filterShops());

    // Search controller listener
    searchController.addListener(() {
      searchQuery.value = searchController.text.trim();
    });
  }

  Future<void> fetchInitialData() async {
    try {
      isLoading.value = true;
      isShopsLoading.value = true;

      // Load categories once (global)
      if (globalCategories.isInitialized &&
          globalCategories.categories.isNotEmpty) {
        categories.assignAll(globalCategories.categories);
      }

      await _refreshShops();
    } catch (e) {
      Get.snackbar('Error', 'Failed to initialize dashboard: $e');
    } finally {
      isLoading.value = false;
      isShopsLoading.value = false;
    }
  }

  /// Refresh only the shops section (used by category/location changes)
  Future<void> _refreshShops() async {
    try {
      isShopsLoading.value = true;

      final categoryIds =
          selectedCategoryIds.isEmpty
              ? <String>[]
              : selectedCategoryIds.toList();

      final allShops = await firestore.getShopsByCategories(categoryIds);

      final filteredByLocation =
          allShops.where((shop) {
            final lat =
                double.tryParse(
                  shop.address?['latitude']?.toString() ?? '0.0',
                ) ??
                0.0;
            final lng =
                double.tryParse(
                  shop.address?['longitude']?.toString() ?? '0.0',
                ) ??
                0.0;
            return locationService.isWithinRadius(lat, lng);
          }).toList();

      shops.assignAll(filteredByLocation);

      // Load products only for currently visible shops
      shopProducts.clear();
      for (final shop in shops) {
        final products = await firestore.getProductsByShop(shop.shopId);
        shopProducts[shop.shopId] = products;
      }

      _filterShops();
    } catch (e) {
      Get.snackbar('Error', 'Failed to update nearby shops');
    } finally {
      isShopsLoading.value = false;
    }
  }

  void toggleCategory(String categoryId) {
    if (selectedCategoryIds.contains(categoryId)) {
      selectedCategoryIds.remove(categoryId);
    } else {
      selectedCategoryIds.add(categoryId);
    }
    // No manual call needed → handled by ever(selectedCategoryIds)
  }

  void selectAll() {
    selectedCategoryIds.clear();
    // Handled by ever()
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

  void _filterShops() {
    final query = searchQuery.value.trim().toLowerCase();

    if (query.isEmpty) {
      filteredShops.assignAll(shops);
      return;
    }

    filteredShops.assignAll(
      shops.where((shop) {
        // Shop name
        if (shop.shopName?.toLowerCase().contains(query) == true) return true;

        // City
        final city =
            (shop.address as Map<String, dynamic>?)?['city']
                ?.toString()
                .toLowerCase();
        if (city?.contains(query) == true) return true;

        // Products
        final products = shopProducts[shop.shopId] ?? [];
        return products.any(
          (p) => p.productName?.toLowerCase().contains(query) == true,
        );
      }).toList(),
    );
  }

  void chooseLocation() {
    Get.to(() => const CustomerLocationPickerPage());
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}
