import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_catalog_visibility.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/global_categories_service.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/LocationPickerBottomSheet.dart'; // Assuming this is the correct import for AppColors

class CategoryWiseProductsController extends GetxController {
  final FirestoreService firestore = FirestoreService();

  final GlobalCategoriesService globalCategories =
      Get.find<GlobalCategoriesService>();

  final RxBool isLoading = true.obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<ProductModel> allProducts = <ProductModel>[].obs;
  final Map<String, ShopModel> _shopsById = <String, ShopModel>{};
  Timer? _rechargeVisibilityTimer;
  int _rechargeRefreshTicks = 0;
  bool _checkingShops = false;

  // Key change: now using RxMap with categoryId as key
  final RxMap<String, List<ProductModel>> displayedCategoryProducts =
      <String, List<ProductModel>>{}.obs;

  // Search
  final RxBool isSearchActive = false.obs;

  final RxString searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  // Filters
  final RxBool showSpecialOnly = false.obs;
  final RxBool showInStockOnly = false.obs;
  final RxString sortBy = 'none'.obs; // 'none', 'price_low', 'price_high'

  // New: Multi-select categories filter
  final RxSet<String> selectedCategoryIds = <String>{}.obs;

  final RxString currentLocation = 'New York, NY'.obs;

  @override
  void onInit() {
    super.onInit();
    fetchData();
    _rechargeVisibilityTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (isClosed) return;
        // Expiry is checked locally every minute; refresh shop status less
        // often to avoid continuous large Firestore reads.
        _updateDisplayedProducts();
        if (++_rechargeRefreshTicks % 5 == 0) {
          unawaited(_refreshRechargeShops());
        }
      },
    );

    searchController.addListener(() {
      searchQuery.value = searchController.text.trim();
    });

    // React to all filter/search changes
    everAll([
      searchQuery,
      showSpecialOnly,
      showInStockOnly,
      sortBy,
      selectedCategoryIds,
    ], (_) => _updateDisplayedProducts());
  }

  Future<void> fetchData() async {
    try {
      isLoading.value = true;
      if (globalCategories.isInitialized &&
          globalCategories.categories.isNotEmpty) {
        categories.assignAll(globalCategories.categories);
      }
      final products = await firestore.getAllProducts();
      final shops = await firestore.getCustomerShopsByIds(
        products.map((p) => p.shopId?.trim() ?? '').toSet(),
      );
      _shopsById
        ..clear()
        ..addEntries(shops.map((s) => MapEntry(s.shopId, s)));
      allProducts.assignAll(products);
      _updateDisplayedProducts();
    } catch (e) {
      _shopsById.clear();
      displayedCategoryProducts.clear();
      Get.snackbar("Error", "Failed to load data: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _refreshRechargeShops() async {
    if (_checkingShops || allProducts.isEmpty || isClosed) return;
    _checkingShops = true;
    try {
      final shops = await firestore.getCustomerShopsByIds(
        allProducts.map((p) => p.shopId?.trim() ?? '').toSet(),
      );
      if (isClosed) return;
      _shopsById
        ..clear()
        ..addEntries(shops.map((s) => MapEntry(s.shopId, s)));
    } catch (_) {
      if (!isClosed) _shopsById.clear();
    } finally {
      _checkingShops = false;
      if (!isClosed) _updateDisplayedProducts();
    }
  }

  void _updateDisplayedProducts() {
    var filteredProducts =
        CustomerCatalogVisibility.filter(allProducts, _shopsById);

    // 1. Category filter (if any selected)
    if (selectedCategoryIds.isNotEmpty) {
      filteredProducts =
          filteredProducts
              .where((p) => selectedCategoryIds.contains(p.categoryId))
              .toList();
    }

    // 2. Search - by product name OR category name
    if (searchQuery.value.isNotEmpty) {
      final query = searchQuery.value.toLowerCase();
      filteredProducts =
          filteredProducts.where((product) {
            final productMatch =
                product.productName?.toLowerCase().contains(query) ?? false;

            // Find category name for this product
            final category = categories.firstWhereOrNull(
              (c) => c.categoryId == product.categoryId,
            );
            final categoryMatch =
                category?.name?.toLowerCase().contains(query) ?? false;

            return productMatch || categoryMatch;
          }).toList();
    }

    // 3. Special items filter
    if (showSpecialOnly.value) {
      filteredProducts =
          filteredProducts.where((p) => p.isSpecialItem == true).toList();
    }

    // 4. In stock filter
    if (showInStockOnly.value) {
      filteredProducts =
          filteredProducts
              .where((p) => p.generalAttributes?['inStock'] == true)
              .toList();
    }

    // 5. Group by category
    final Map<String, List<ProductModel>> grouped = {};
    for (var p in filteredProducts) {
      final catId = p.categoryId ?? 'uncategorized';
      grouped.putIfAbsent(catId, () => []).add(p);
    }

    // 6. Sort within each group
    for (var entry in grouped.entries) {
      var list = entry.value;
      if (sortBy.value == 'price_low') {
        list.sort(
          (a, b) => (a.generalAttributes?['sellingPrice'] ?? 0).compareTo(
            b.generalAttributes?['sellingPrice'] ?? 0,
          ),
        );
      } else if (sortBy.value == 'price_high') {
        list.sort(
          (a, b) => (b.generalAttributes?['sellingPrice'] ?? 0).compareTo(
            a.generalAttributes?['sellingPrice'] ?? 0,
          ),
        );
      }
    }

    displayedCategoryProducts.value = grouped;
  }

  // Toggle category in filter
  void toggleCategoryFilter(String categoryId) {
    if (selectedCategoryIds.contains(categoryId)) {
      selectedCategoryIds.remove(categoryId);
    } else {
      selectedCategoryIds.add(categoryId);
    }
  }

  void clearCategoryFilters() {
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

  void chooseLocation() {
    Get.to(() => CustomerLocationPickerPage());
  }

  void showFilters(BuildContext context) {
    Get.bottomSheet(
      backgroundColor: Colors.white,

      SafeArea(
        bottom: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 0),
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                const Text(
                  'Filters',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                // ── Multi-select Categories Dropdown ──────────────────────────────
                const Text(
                  'Select Categories',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),

                // Dropdown with multi-selection
                Obx(
                  () => DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    hint: const Text('Select categories...'),
                    isExpanded: true,
                    items:
                        categories.map((cat) {
                          return DropdownMenuItem<String>(
                            value: cat.categoryId,
                            child: Text(cat.name ?? 'Unknown'),
                          );
                        }).toList(),
                    // Important: We don't set value because it's multi-select
                    value: null,
                    onChanged: (selectedId) {
                      if (selectedId != null) {
                        toggleCategoryFilter(selectedId);
                      }
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // Show selected categories as removable chips
                Obx(() {
                  if (selectedCategoryIds.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        selectedCategoryIds.map((catId) {
                          final category = categories.firstWhereOrNull(
                            (c) => c.categoryId == catId,
                          );

                          return Chip(
                            label: Text(
                              category?.name ?? 'Unknown',
                              style: const TextStyle(fontSize: 13),
                            ),
                            backgroundColor: Colors.blue.shade50,
                            deleteIcon: const Icon(Icons.close, size: 18),
                            onDeleted: () => toggleCategoryFilter(catId),
                          );
                        }).toList(),
                  );
                }),
                Divider(
                  color: AppColors.textFieldBg,
                  thickness: 1,
                  // indent: 5,
                  // endIndent: 5,
                ),

                // ── Other filters remain the same ────────────────────────────────
                Obx(
                  () => SwitchListTile(
                    title: const Text('Special items only'),
                    value: showSpecialOnly.value,
                    onChanged: (v) => showSpecialOnly.value = v,
                  ),
                ),
                Obx(
                  () => SwitchListTile(
                    title: const Text('In stock only'),
                    value: showInStockOnly.value,
                    onChanged: (v) => showInStockOnly.value = v,
                  ),
                ),

                Divider(
                  color: AppColors.textFieldBg,
                  thickness: 1,
                  // indent: 5,
                  // endIndent: 5,
                ),
                const Text(
                  'Sort by price',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                Obx(
                  () => RadioListTile<String>(
                    title: const Text('None'),
                    value: 'none',
                    groupValue: sortBy.value,
                    onChanged: (v) => sortBy.value = v!,
                  ),
                ),
                Obx(
                  () => RadioListTile<String>(
                    title: const Text('Low to High'),
                    value: 'price_low',
                    groupValue: sortBy.value,
                    onChanged: (v) => sortBy.value = v!,
                  ),
                ),
                Obx(
                  () => RadioListTile<String>(
                    title: const Text('High to Low'),
                    value: 'price_high',
                    groupValue: sortBy.value,
                    onChanged: (v) => sortBy.value = v!,
                  ),
                ),

                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        clearCategoryFilters();
                        showSpecialOnly.value = false;
                        showInStockOnly.value = false;
                        sortBy.value = 'none';
                      },
                      child: const Text('Reset All'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28.0),
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  void onClose() {
    _rechargeVisibilityTimer?.cancel();
    searchController.dispose();
    super.onClose();
  }
}
