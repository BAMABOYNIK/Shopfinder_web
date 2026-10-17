import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/firestore_service.dart';

class CategoryProductsFullController extends GetxController {
  final FirestoreService firestore = FirestoreService();

  // Received data
  String categoryId = 'unknown';
  String categoryName = 'Products';
  final RxList<ProductModel> allProducts = <ProductModel>[].obs;

  // Filtered results
  final RxList<ProductModel> displayedProducts = <ProductModel>[].obs;

  // Search
  final RxString searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  // Filters
//  final RxBool showSpecialOnly = false.obs;
  final RxBool showPremiumOnly = false.obs;
  final RxBool showInStockOnly = false.obs;
  final RxString sortBy = 'none'.obs; // 'none', 'price_low', 'price_high'

  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();

    // Get passed data
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null) {
      categoryId = args['categoryId'] ?? 'unknown';
      categoryName = args['categoryName'] ?? 'Products';
      final productsList = args['products'] as List<dynamic>?;
      if (productsList != null) {
        allProducts.value = productsList.cast<ProductModel>();
      }
    }

    searchController.addListener(() {
      searchQuery.value = searchController.text.trim();
    });

    // React to all changes
    everAll([
      searchQuery,
      //showSpecialOnly,
      showPremiumOnly,
      showInStockOnly,
      sortBy,
    ], (_) => _applyFilters());

    _applyFilters();
    _hydrateCategoryFromCatalog();
  }

  Future<void> _hydrateCategoryFromCatalog() async {
    try {
      final catalog = await firestore.getAllProducts();
      final merged = <ProductModel>[];
      final usedIds = <String>{};

      void addUnique(Iterable<ProductModel> products) {
        for (final product in products) {
          if (product.categoryId != categoryId) continue;
          final id = product.productId;
          if (id.isEmpty || !usedIds.add(id)) continue;
          merged.add(product);
        }
      }

      // Keep the locally supplied products first, then broaden geographically
      // by filling from the full catalog while the category stays strict.
      addUnique(allProducts);
      addUnique(catalog);
      allProducts.assignAll(merged);
      _applyFilters();
    } catch (_) {
      // The products supplied by the previous screen remain usable if the
      // wider catalog cannot be loaded.
    } finally {
      isLoading.value = false;
    }
  }

  void _applyFilters() {
    var products = allProducts.toList();

    // Search
    if (searchQuery.value.isNotEmpty) {
      final query = searchQuery.value.toLowerCase();
      products =
          products.where((p) {
            return (p.productName?.toLowerCase().contains(query) ?? false);
          }).toList();
    }

   /* // Special only
    if (showSpecialOnly.value) {
      products = products.where((p) => p.isSpecialItem == true).toList();
   }*/
    // Premium only
    if (showPremiumOnly.value) {
      products = products.where((p) => p.isPremium).toList();
    }

    // In stock only
    if (showInStockOnly.value) {
      products =
          products
              .where((p) => p.generalAttributes?['inStock'] == true)
              .toList();
    }

    // Sort
    if (sortBy.value == 'price_low') {
      products.sort(
        (a, b) => (a.generalAttributes?['sellingPrice'] ?? 0).compareTo(
          b.generalAttributes?['sellingPrice'] ?? 0,
        ),
      );
    } else if (sortBy.value == 'price_high') {
      products.sort(
        (a, b) => (b.generalAttributes?['sellingPrice'] ?? 0).compareTo(
          a.generalAttributes?['sellingPrice'] ?? 0,
        ),
      );
    }

    displayedProducts.value = products;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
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
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Filter Products',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Obx(
                  () => SwitchListTile(
                  /*  title: const Text('Special items only'),
                    value: showSpecialOnly.value,
                    onChanged: (v) => showSpecialOnly.value = v,*/
                    title: const Text('Premium products only'),
                    value: showPremiumOnly.value,
                    onChanged: (v) => showPremiumOnly.value = v,
                  ),
                ),
                Obx(
                  () => SwitchListTile(
                    title: const Text('In stock only'),
                    value: showInStockOnly.value,
                    onChanged: (v) => showInStockOnly.value = v,
                  ),
                ),
                const SizedBox(height: 16),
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
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                         // showSpecialOnly.value = false;
                          showPremiumOnly.value = false;
                          showInStockOnly.value = false;
                          sortBy.value = 'none';
                        },
                        child: const Text('Reset'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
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
    searchController.dispose();
    super.onClose();
  }
}
