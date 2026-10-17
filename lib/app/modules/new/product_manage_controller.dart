// product_manage_controller.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/models/product_model.dart';
import '../../data/models/shop_model.dart';

class ProductController extends GetxController {
  final RxList<ProductModel> allProducts = <ProductModel>[].obs;
  final RxList<ProductModel> filteredProducts = <ProductModel>[].obs;

  final RxBool isLoading = true.obs;
  final RxString searchQuery = ''.obs;

  final TextEditingController searchController = TextEditingController();

  // Cache: shopId → ShopModel
  final RxMap<String, ShopModel> shopCache = <String, ShopModel>{}.obs;

  // Pagination
  final int pageSize = 10;
  final RxInt currentPage = 1.obs;

  // Filters
  final RxString selectedFilter = 'all'.obs;     // all | special | normal
  final RxString selectedCategory = 'all'.obs;

  // Stats
  final RxInt totalProducts = 0.obs;
  final RxInt todayProducts = 0.obs;
  final RxInt weekProducts = 0.obs;
  final RxInt monthProducts = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchProducts();
    ever(searchQuery, (_) => _runFilters());
    ever(selectedFilter, (_) => _runFilters());
    ever(selectedCategory, (_) => _runFilters());
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  // ─── FETCH PRODUCTS + SHOP DATA ─────────────────────────────────────────────
  Future<void> fetchProducts() async {
    isLoading.value = true;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();

      List<ProductModel> products = [];

      for (var doc in snapshot.docs) {
        ProductModel product = ProductModel.fromMap(doc.data());

        // Fetch Shop if shopId exists and not cached
        if (product.shopId != null && product.shopId!.isNotEmpty) {
          if (!shopCache.containsKey(product.shopId)) {
            final shopDoc = await FirebaseFirestore.instance
                .collection('shops')
                .doc(product.shopId)
                .get();

            if (shopDoc.exists) {
              shopCache[product.shopId!] = ShopModel.fromMap(shopDoc.data()!);
            }
          }
        }

        products.add(product);
      }

      allProducts.value = products;
      _calculateStats(products);
      _runFilters();
    } catch (e) {
      debugPrint('Error fetching products: $e');
      Get.snackbar('Error', 'Failed to load products');
    } finally {
      isLoading.value = false;
    }
  }

  // ─── STATS ──────────────────────────────────────────────────────────────────
  void _calculateStats(List<ProductModel> products) {
    totalProducts.value = products.length;
    final now = DateTime.now();

    todayProducts.value = products.where((p) {
      final d = _toDate(p.createdAt);
      return d != null && d.year == now.year && d.month == now.month && d.day == now.day;
    }).length;

    weekProducts.value = products.where((p) {
      final d = _toDate(p.createdAt);
      return d != null && now.difference(d).inDays <= 7;
    }).length;

    monthProducts.value = products.where((p) {
      final d = _toDate(p.createdAt);
      return d != null && now.difference(d).inDays <= 30;
    }).length;
  }

  DateTime? _toDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    try {
      return (value as Timestamp).toDate();
    } catch (_) {
      return null;
    }
  }

  // ─── FILTERS ────────────────────────────────────────────────────────────────
  void _runFilters() {
    List<ProductModel> list = List.from(allProducts);

    final q = searchQuery.value.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((p) {
        return (p.productName ?? '').toLowerCase().contains(q) ||
            (p.shopId ?? '').toLowerCase().contains(q) ||
            (p.categoryId ?? '').toLowerCase().contains(q);
      }).toList();
    }

    // Special Filter
    if (selectedFilter.value == 'special') {
      list = list.where((p) => p.isSpecialItem == true).toList();
    } else if (selectedFilter.value == 'normal') {
      list = list.where((p) => p.isSpecialItem != true).toList();
    }

    // Category Filter
    if (selectedCategory.value != 'all') {
      list = list.where((p) => p.categoryId == selectedCategory.value).toList();
    }

    filteredProducts.value = list;
    currentPage.value = 1;
  }

  void clearSearch() {
    searchQuery.value = '';
    searchController.clear();
  }

  // ─── PAGINATION ─────────────────────────────────────────────────────────────
  List<ProductModel> get paginatedProducts {
    final start = (currentPage.value - 1) * pageSize;
    if (start >= filteredProducts.length) return [];
    final end = (start + pageSize).clamp(0, filteredProducts.length);
    return filteredProducts.sublist(start, end);
  }

  int get totalPages => filteredProducts.isEmpty ? 1 : (filteredProducts.length / pageSize).ceil();

  // ─── ACTIONS ────────────────────────────────────────────────────────────────
  Future<void> toggleSpecial(ProductModel product) async { /* Your existing code */ }
  void onEditProduct(ProductModel product) { /* Your code */ }
  void onDeleteProduct(ProductModel product) { /* Your code */ }

  // Helper to get shop from cache
  ShopModel? getShop(String? shopId) {
    if (shopId == null || shopId.isEmpty) return null;
    return shopCache[shopId];
  }
}