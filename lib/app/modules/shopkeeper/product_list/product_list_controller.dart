import '../../../data/models/shop_category_request.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_collection_model.dart';
import '../../../data/services/shop_collection_service.dart';
import '../../../data/services/shop_global.dart';

class ProductListController extends GetxController {
  var products = <ProductModel>[].obs;
  var filteredProducts = <ProductModel>[].obs;
  final TextEditingController searchController = TextEditingController();

  var selectedCategoryId = ''.obs;
  var selectedCollectionId = ''.obs;
  var selectedSubCollectionId = ''.obs;
  var selectedThirdCollectionId = ''.obs;
  var showSpecialOnly = false.obs;
  var searchQuery = ''.obs;

  var isLoading = true.obs;
  var hasError = false.obs;
  var errorMessage = ''.obs;

  var shopCategories = <Map<String, dynamic>>[].obs;
  var shopCollections = <ShopCollectionModel>[].obs;
  final ShopCollectionService _collectionService = ShopCollectionService();
  StreamSubscription<List<ShopCollectionModel>>? _collectionSubscription;

  @override
  void onInit() {
    super.onInit();

    searchController.addListener(() {
      searchQuery.value = searchController.text;
      applyFilters();
    });

    ever(searchQuery, (String query) {
      if (searchController.text != query) {
        searchController.text = query;
      }
    });

    _loadShopCategories();
    _watchShopCollections();
    loadProducts();

    everAll([
      searchQuery,
      selectedCategoryId,
      selectedCollectionId,
      selectedSubCollectionId,
      selectedThirdCollectionId,
      showSpecialOnly,
    ], (_) => applyFilters());
  }

  void _loadShopCategories() {
    final categories = ShopGlobal.instance.shopCategories;
    if (categories != null && categories.isNotEmpty) {
      shopCategories.assignAll(categories);
    }
  }

  void _watchShopCollections() {
    final shopId = ShopGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;

    _collectionSubscription?.cancel();
    _collectionSubscription = _collectionService.watchCollections(shopId).listen(
      (items) {
        shopCollections.assignAll(items);
        _validateCollectionFilters();
      },
      onError: (Object e) {
        debugPrint('Failed to watch collections for product filters: $e');
      },
    );
  }

  Future<void> refreshCollections() async {
    final shopId = ShopGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;
    try {
      final items = await _collectionService.getCollections(shopId);
      shopCollections.assignAll(items);
      _validateCollectionFilters();
    } catch (e) {
      debugPrint('Failed to refresh collections for product filters: $e');
    }
  }

  List<ShopCollectionModel> _sorted(Iterable<ShopCollectionModel> source) {
    final items = source.toList();
    items.sort((a, b) {
      final sort = a.sortOrder.compareTo(b.sortOrder);
      return sort != 0
          ? sort
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  ShopCollectionModel? collectionById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final item in shopCollections) {
      if (item.collectionId == id) return item;
    }
    return null;
  }

  List<ShopCollectionModel> get rootCollections =>
      _sorted(shopCollections.where((item) => item.isRoot));

  List<ShopCollectionModel> get filteredSubCollections {
    if (selectedCollectionId.value.isEmpty) return <ShopCollectionModel>[];
    return _sorted(shopCollections.where(
      (item) => item.parentCollectionId == selectedCollectionId.value,
    ));
  }

  List<ShopCollectionModel> get filteredThirdCollections {
    if (selectedSubCollectionId.value.isEmpty) return <ShopCollectionModel>[];
    return _sorted(shopCollections.where(
      (item) => item.parentCollectionId == selectedSubCollectionId.value,
    ));
  }

  ShopCollectionModel? get selectedRootCollection {
    final item = collectionById(selectedCollectionId.value);
    return item?.isRoot == true ? item : null;
  }

  ShopCollectionModel? get selectedSubCollection {
    final item = collectionById(selectedSubCollectionId.value);
    return item?.parentCollectionId == selectedCollectionId.value ? item : null;
  }

  ShopCollectionModel? get selectedThirdCollection {
    final item = collectionById(selectedThirdCollectionId.value);
    return item?.parentCollectionId == selectedSubCollectionId.value
        ? item
        : null;
  }

  void _validateCollectionFilters() {
    if (selectedCollectionId.value.isNotEmpty && selectedRootCollection == null) {
      selectCollectionFilter(null);
      return;
    }
    if (selectedSubCollectionId.value.isNotEmpty && selectedSubCollection == null) {
      selectedSubCollectionId.value = '';
      selectedThirdCollectionId.value = '';
      return;
    }
    if (selectedThirdCollectionId.value.isNotEmpty &&
        selectedThirdCollection == null) {
      selectedThirdCollectionId.value = '';
    }
  }

  void selectCollectionFilter(String? value) {
    selectedCollectionId.value = value ?? '';
    selectedSubCollectionId.value = '';
    selectedThirdCollectionId.value = '';
  }

  void selectSubCollectionFilter(String? value) {
    selectedSubCollectionId.value = value ?? '';
    selectedThirdCollectionId.value = '';
  }

  void selectThirdCollectionFilter(String? value) {
    selectedThirdCollectionId.value = value ?? '';
  }

  String get selectedCollectionPath {
    final parts = <String>[
      if (selectedRootCollection != null) selectedRootCollection!.name,
      if (selectedSubCollection != null) selectedSubCollection!.name,
      if (selectedThirdCollection != null) selectedThirdCollection!.name,
    ];
    return parts.isEmpty ? 'All' : parts.join(' → ');
  }

  String getCollectionPath(ProductModel product) {
    final parts = <String>[];
    final root = collectionById(product.collectionId);
    final sub = collectionById(product.subCollectionId);
    final third = collectionById(product.thirdCollectionId);
    if (root != null) parts.add(root.name);
    if (sub != null) parts.add(sub.name);
    if (third != null) parts.add(third.name);
    return parts.join(' → ');
  }

  Future<void> loadProducts() async {
    try {
      hasError.value = false;
      isLoading.value = true;

      final shopId = ShopGlobal.instance.shopId;
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .where('shopId', isEqualTo: shopId)
          .orderBy('createdAt', descending: true)
          .get();

      products.value =
          snapshot.docs.map((doc) => ProductModel.fromMap(doc.data())).toList();
      applyFilters();
    } catch (e) {
      hasError.value = true;
      errorMessage.value = e.toString();
      Get.snackbar('Error', 'Failed to load products: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshData() async {
    await Future.wait([loadProducts(), refreshCollections()]);
  }

  void applyFilters() {
    var list = products.toList();

    if (searchQuery.value.isNotEmpty) {
      final query = searchQuery.value.toLowerCase().trim();
      list = list
          .where(
            (p) =>
                (p.productName ?? '').toLowerCase().contains(query) ||
                p.productId.toLowerCase().contains(query),
          )
          .toList();
    }

    if (selectedCategoryId.value.isNotEmpty) {
      final category = shopCategories.firstWhereOrNull(
        (item) => item['categoryId'] == selectedCategoryId.value);
      list = list.where((p) => p.categoryId == selectedCategoryId.value ||
          (category != null && ShopCategoryRequest.matches(category, p.categoryId))).toList();
    }
    if (selectedCollectionId.value.isNotEmpty) {
      list = list.where((p) => p.collectionId == selectedCollectionId.value).toList();
    }
    if (selectedSubCollectionId.value.isNotEmpty) {
      list = list
          .where((p) => p.subCollectionId == selectedSubCollectionId.value)
          .toList();
    }
    if (selectedThirdCollectionId.value.isNotEmpty) {
      list = list
          .where((p) => p.thirdCollectionId == selectedThirdCollectionId.value)
          .toList();
    }
    if (showSpecialOnly.value) {
      list = list.where((p) => p.isSpecialItem == true).toList();
    }

    filteredProducts.value = list;
  }

  Future<void> assignProductToCollection({
    required ProductModel product,
    String? collectionId,
    String? subCollectionId,
    String? thirdCollectionId,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(product.productId)
          .update({
        'collectionId': _nullableId(collectionId),
        'subCollectionId': _nullableId(subCollectionId),
        'thirdCollectionId': _nullableId(thirdCollectionId),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await loadProducts();
      Get.snackbar(
        'Collection updated',
        collectionId == null || collectionId.isEmpty
            ? 'Product is now in All only.'
            : 'Product was added to the selected collection.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Could not update collection', e.toString());
    }
  }

  dynamic _nullableId(String? value) {
    final clean = value?.trim() ?? '';
    return clean.isEmpty ? null : clean;
  }

  String getCategoryName(String categoryId) {
    try {
      return shopCategories.firstWhere(
        (cat) => ShopCategoryRequest.matches(cat, categoryId),
        orElse: () => {'categoryName': 'Unknown'},
      )['categoryName'];
    } catch (_) {
      return 'Unknown';
    }
  }

  @override
  void onClose() {
    _collectionSubscription?.cancel();
    searchController.dispose();
    super.onClose();
  }
}
