import 'package:shopfinder/app/utils/document_id.dart';
import 'dashboard_feed.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_collection_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/session_sign_out.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/product_quota_service.dart';

import '../../../data/services/shop_collection_service.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/user_global.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';

class ShopDashboardController extends GetxController {
  int _catalogueVersion = 0;
  Map<String,dynamic> shopFields = const {};
  late final _feed = DashboardFeed<Map<String,dynamic>>(
    subscribe: (id) => FirebaseFirestore.instance.collection('shops').doc(id)
        .snapshots().map((doc) {
          final data = doc.data();
          if (data == null || UserGlobal.instance.shopId != id) return null;
          return <String, dynamic>{...data, 'shopId': doc.id};
        }),
    apply: (data) {
      shopFields = data ?? const {};
      if (data == null) {
        _catalogueVersion++;
        shop.value = null;
        recentProducts.clear();
        banners.clear();
        totalProducts.value = activeProducts.value = outOfStock.value = 0;
        isLoading.value = false;
        return;
      }
      final model = ShopModel.fromMap(data);
      ShopGlobal.instance.setShop(model);
      shop.value = model;
      isShopOpen.value = model.isOpen ?? false;
      totalCategories.value = model.shopCategories?.length ?? 0;
      _assignBanners(model.banners ?? const []);
    },
    products: _readCatalogue,
    failed: (error) {
      isLoading.value = false;
      debugPrint('Dashboard data error: $error');
      Get.snackbar('Error', 'Unable to refresh dashboard',
          backgroundColor: AppColors.error, colorText: Colors.white);
    },
  );
  StreamSubscription<List<ShopCollectionModel>>? _collectionSub;

  final shop = Rxn<ShopModel>();
  final shopCollections = <ShopCollectionModel>[].obs;
  final selectedCollectionId = ''.obs;
  final selectedSubCollectionId = ''.obs;
  final selectedThirdCollectionId = ''.obs;
  final ShopCollectionService _collectionService = ShopCollectionService();

  /// Kept as [recentProducts] so the rest of the existing project does not
  /// require renaming. The dashboard now loads the complete shop catalogue so
  /// every real product category can be rendered below the banner carousel.
  final recentProducts = <ProductModel>[].obs;
  final banners = <Map<String, dynamic>>[].obs;
  final totalProducts = 0.obs;
  final activeProducts = 0.obs;
  final outOfStock = 0.obs;
  final totalCategories = 0.obs;
  final isLoading = true.obs;
  final isShopOpen = false.obs;
  final nextOpenTime = ''.obs;

  final isSearchOpen = false.obs;
  final searchController = TextEditingController();

  final selectedProductIds = <String>{}.obs;
  final isSelectionMode = false.obs;
  final firestoreService = FirestoreService();

  // 0 = hidden, 1 = point at three-dot menu, 2 = point at Plans & Recharges.
  final activationGuideStep = 0.obs;

  // A shop dismissed with "Remind Later" should not be prompted repeatedly
  // during the same running app/browser session. The persisted pending flag is
  // intentionally left untouched so the prompt returns on a later session.
  static final Set<String> _activationRemindedLaterThisSession = <String>{};

  bool _activationPromptRunning = false;

  Future<void> _maybeShowActivationGuide() async {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty ||
        _activationRemindedLaterThisSession.contains(shopId)) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('shop_activation_guide_$shopId') != true) return;

    await Future<void>.delayed(const Duration(seconds: 3));
    if (isClosed || Get.context == null ||
        _activationRemindedLaterThisSession.contains(shopId)) return;
    Get.rawSnackbar(
      snackPosition: SnackPosition.TOP,
      snackStyle: SnackStyle.FLOATING,
      duration: const Duration(days: 365),
      isDismissible: false,
      backgroundColor: Colors.transparent,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      borderRadius: 20,
      animationDuration: const Duration(milliseconds: 450),

      messageText: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF6F8FF),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFE7EAF3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E293B).withOpacity(0.12),
              blurRadius: 25,
              spreadRadius: 1,
              offset: const Offset(0, 10),
            ),
          ],
        ),

        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Premium top accent
            Container(
              height: 4,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFFB74D),
                    Color(0xFFFF7043),
                    Color(0xFF6366F1),
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Header
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // Premium icon
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFFFF3E0),
                              Color(0xFFFFE0B2),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: Color(0xFFF59E0B),
                          size: 27,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            const Text(
                              'Your shop is not live yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                                letterSpacing: -0.3,
                              ),
                            ),

                            const SizedBox(height: 6),

                            // Status badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF4E5),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 7,
                                    color: Color(0xFFF59E0B),
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'ACTION REQUIRED',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Description
                  const Text(
                    'Your shop is currently hidden from customers. '
                        'Choose a plan to publish your shop and start '
                        'reaching the world.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.55,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF64748B),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Divider
                  Container(
                    height: 1,
                    color: const Color(0xFFE9EDF5),
                  ),

                  const SizedBox(height: 14),

                  // Action buttons
                  Row(
                    children: [

                      // Remind later
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            _activationRemindedLaterThisSession.add(shopId);
                            activationGuideStep.value = 0;
                            Get.closeCurrentSnackbar();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF64748B),
                            side: const BorderSide(
                              color: Color(0xFFE2E8F0),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Remind Later',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      // Go Ahead
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Get.closeCurrentSnackbar();
                            activationGuideStep.value = 1;
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4F46E5),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                          ),
                          label: const Text(
                            'Go Ahead',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void activationMenuOpened() {
    if (activationGuideStep.value == 1) activationGuideStep.value = 2;
  }

  Future<void> finishActivationGuide() async {
    if (activationGuideStep.value == 0) return;
    activationGuideStep.value = 0;
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('shop_activation_guide_$shopId');
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      selectedCollectionId.value = args['collectionId']?.toString() ?? '';
      selectedSubCollectionId.value =
          args['subCollectionId']?.toString() ?? '';
      selectedThirdCollectionId.value =
          args['thirdCollectionId']?.toString() ?? '';
    }
  }

  @override
  void onReady() {
    super.onReady();
    if (isClosed) return;
    checkAndRedirectIfNoShop();
    listenToShop();
    watchCollections();
    _maybeShowActivationGuide();
  }

  @override
  void onClose() {
    _catalogueVersion++;
    _feed.dispose();
    _collectionSub?.cancel();
    searchController.dispose();
    super.onClose();
  }

  void checkAndRedirectIfNoShop() {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) {
      Get.toNamed(AppRoutes.createShop);
    }
  }

  void listenToShop() {
    final id = UserGlobal.instance.shopId;
    if (id != null && id.isNotEmpty) _feed.watch(id);
  }

  void watchCollections() {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;

    _collectionSub?.cancel();
    _collectionSub = _collectionService.watchCollections(shopId).listen(
      (items) {
        shopCollections.assignAll(items.where((item) => item.isActive));
        _validateCollectionSelection();
      },
      onError: (Object error) {
        debugPrint('Dashboard collection stream error: $error');
      },
    );
  }

  List<ShopCollectionModel> get rootCollections {
    final items = shopCollections.where((item) => item.isRoot).toList();
    items.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0
          ? byOrder
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  List<ShopCollectionModel> get selectedSubCollections {
    final rootId = selectedCollectionId.value;
    if (rootId.isEmpty) return <ShopCollectionModel>[];
    final items = shopCollections
        .where((item) => item.parentCollectionId == rootId)
        .toList();
    items.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0
          ? byOrder
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  List<ShopCollectionModel> get selectedThirdCollections {
    final subId = selectedSubCollectionId.value;
    if (subId.isEmpty) return <ShopCollectionModel>[];
    final items = shopCollections
        .where((item) => item.parentCollectionId == subId)
        .toList();
    items.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0
          ? byOrder
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  ShopCollectionModel? get selectedRootCollection {
    final id = selectedCollectionId.value;
    if (id.isEmpty) return null;
    for (final item in shopCollections) {
      if (item.collectionId == id && item.isRoot) return item;
    }
    return null;
  }

  ShopCollectionModel? get selectedSubCollection {
    final id = selectedSubCollectionId.value;
    if (id.isEmpty) return null;
    for (final item in shopCollections) {
      if (item.collectionId == id &&
          item.parentCollectionId == selectedCollectionId.value) {
        return item;
      }
    }
    return null;
  }

  ShopCollectionModel? get selectedThirdCollection {
    final id = selectedThirdCollectionId.value;
    if (id.isEmpty) return null;
    for (final item in shopCollections) {
      if (item.collectionId == id &&
          item.parentCollectionId == selectedSubCollectionId.value) {
        return item;
      }
    }
    return null;
  }

  String get selectedCollectionLabel {
    final root = selectedRootCollection;
    if (root == null) return 'All';
    final sub = selectedSubCollection;
    final third = selectedThirdCollection;
    if (sub == null) return root.name;
    if (third == null) return '${root.name} → ${sub.name}';
    return '${root.name} → ${sub.name} → ${third.name}';
  }

  void selectDashboardCollection(String? collectionId) {
    selectedCollectionId.value = collectionId ?? '';
    selectedSubCollectionId.value = '';
    selectedThirdCollectionId.value = '';
  }

  void selectDashboardSubCollection(String? subCollectionId) {
    selectedSubCollectionId.value = subCollectionId ?? '';
    selectedThirdCollectionId.value = '';
  }

  void selectDashboardThirdCollection(String? thirdCollectionId) {
    selectedThirdCollectionId.value = thirdCollectionId ?? '';
  }

  List<ProductModel> filterBySelectedCollection(Iterable<ProductModel> source) {
    final rootId = selectedCollectionId.value;
    final subId = selectedSubCollectionId.value;
    final thirdId = selectedThirdCollectionId.value;
    return source.where((product) {
      if (product.isDeleted == true) return false;
      if (rootId.isNotEmpty && product.collectionId != rootId) return false;
      if (subId.isNotEmpty && product.subCollectionId != subId) return false;
      if (thirdId.isNotEmpty && product.thirdCollectionId != thirdId) return false;
      return true;
    }).toList();
  }

  void _validateCollectionSelection() {
    final rootId = selectedCollectionId.value;
    if (rootId.isNotEmpty &&
        !shopCollections.any(
          (item) => item.isRoot && item.collectionId == rootId,
        )) {
      selectedCollectionId.value = '';
      selectedSubCollectionId.value = '';
      selectedThirdCollectionId.value = '';
      return;
    }

    final subId = selectedSubCollectionId.value;
    if (subId.isNotEmpty &&
        !shopCollections.any(
          (item) =>
              item.collectionId == subId &&
              item.parentCollectionId == selectedCollectionId.value,
        )) {
      selectedSubCollectionId.value = '';
      selectedThirdCollectionId.value = '';
    }

    final thirdId = selectedThirdCollectionId.value;
    if (thirdId.isNotEmpty &&
        !shopCollections.any(
          (item) =>
              item.collectionId == thirdId &&
              item.parentCollectionId == selectedSubCollectionId.value,
        )) {
      selectedThirdCollectionId.value = '';
    }
  }

  Future<void> loadShopAndData() => loadProducts();

  void _assignBanners(List<dynamic> values) {
    banners.assignAll(
      values
          .where((value) => value != null && value.toString().isNotEmpty)
          .map((value) => <String, dynamic>{'imageUrl': value.toString()}),
    );
  }

  Future<void> loadProducts() async {
    final id = UserGlobal.instance.shopId;
    if (id != null && id.isNotEmpty) await _feed.refresh(id);
  }

  Future<void> _readCatalogue(String shopId) async {
    final version = ++_catalogueVersion;
    try {
      // Do not limit this query to 10. The new dashboard builds one horizontal
      // section per real category, so it needs the full shop catalogue.
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .where('shopId', isEqualTo: shopId)
          .orderBy('createdAt', descending: true)
          .get();

      if (version != _catalogueVersion || !_feed.active(shopId) ||
          UserGlobal.instance.shopId != shopId) return;
      final listedDocs = snapshot.docs
          .where((doc) => ShopProductQuota.isListedProduct(doc.data()))
          .toList();
      recentProducts.assignAll(
        listedDocs.map((doc) => ProductModel.fromMap({...doc.data(), 'productId': doc.id})),
      );

      totalProducts.value = listedDocs.length;
      activeProducts.value = listedDocs.where((doc) {
        return doc.data()['generalAttributes']?['inStock'] == true;
      }).length;
      outOfStock.value = totalProducts.value - activeProducts.value;
    } finally {
      if (version == _catalogueVersion) isLoading.value = false;
    }
  }

  Future<void> _refreshMovedProduct(String id) async {
    final ownerShop = UserGlobal.instance.shopId;
    if (ownerShop == null || !_feed.active(ownerShop)) return;
    // A catalogue request already in flight may predate this write.
    await _feed.settled;
    if (!_feed.active(ownerShop) || UserGlobal.instance.shopId != ownerShop) return;
    final version = _catalogueVersion;
    try {
      final doc = await FirebaseFirestore.instance.collection('products').doc(requireDocumentId(id)).get();
      if (!_feed.active(ownerShop) || UserGlobal.instance.shopId != ownerShop ||
          version != _catalogueVersion) return;
      final data = doc.data();
      final index = recentProducts.indexWhere((item) => item.productId == id);
      if (index < 0 || data == null || data['shopId'] != ownerShop ||
          !ShopProductQuota.isListedProduct(data)) {
        await loadProducts();
        return;
      }
      recentProducts[index] = ProductModel.fromMap({...data, 'productId': doc.id});
      activeProducts.value = recentProducts.where(
          (item) => item.generalAttributes?['inStock'] == true).length;
      outOfStock.value = recentProducts.length - activeProducts.value;
    } catch (_) {
      if (_feed.active(ownerShop) && UserGlobal.instance.shopId == ownerShop) {
        await loadProducts();
      }
    }
  }

  Future<void> toggleShopOpen(bool value) async {
    final shopId = ShopGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;

    final previousValue = isShopOpen.value;
    isShopOpen.value = value;

    try {
      await FirebaseFirestore.instance.collection('shops').doc(shopId).update({
        'isOpen': value,
      });
      ShopGlobal.instance.updateIsOpen(value);

      Get.snackbar(
        'Success',
        value ? 'Shop opened!' : 'Shop closed',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      isShopOpen.value = previousValue;
      ShopGlobal.instance.updateIsOpen(previousValue);
      Get.snackbar(
        'Error',
        'Failed to update status',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> refreshData() async {
    await loadShopAndData();
  }

  int get allProductLimit => shop.value == null
      ? ShopProductQuota.freeProductLimit
      : ShopProductQuota.fromShopModel(shop.value!).limit;

  bool get isFreeProductPlan => shop.value == null ||
      !ShopProductQuota.fromShopModel(shop.value!).hasPaidPlan;

  bool get canAddProduct => totalProducts.value < allProductLimit;

  Future<void> openAddProduct() async {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) {
      Get.snackbar(
        'Shop unavailable',
        'Please sign in to your shopkeeper account and reopen your shop.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    await Get.toNamed(
      AppRoutes.addProduct,
      arguments: {
        if (selectedCollectionId.value.isNotEmpty)
          'collectionId': selectedCollectionId.value,
        if (selectedSubCollectionId.value.isNotEmpty)
          'subCollectionId': selectedSubCollectionId.value,
        if (selectedThirdCollectionId.value.isNotEmpty)
          'thirdCollectionId': selectedThirdCollectionId.value,
      },
    );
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
          .doc(requireDocumentId(product.productId))
          .update({
        'collectionId': _nullableCollectionId(collectionId),
        'subCollectionId': _nullableCollectionId(subCollectionId),
        'thirdCollectionId': _nullableCollectionId(thirdCollectionId),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _refreshMovedProduct(product.productId);
      Get.snackbar(
        'Collection updated',
        collectionId == null || collectionId.isEmpty
            ? 'Product is now unclassified and remains visible in All.'
            : 'Product was added to the selected collection.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Could not update collection',
        e.toString(),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  dynamic _nullableCollectionId(String? value) {
    final clean = value?.trim() ?? '';
    return clean.isEmpty ? null : clean;
  }

  void toggleSelection(String productId) {
    if (productId.isEmpty) return;

    if (selectedProductIds.contains(productId)) {
      selectedProductIds.remove(productId);
    } else {
      selectedProductIds.add(productId);
    }

    if (selectedProductIds.isEmpty) {
      isSelectionMode.value = false;
    }
  }

  void clearSelection() {
    selectedProductIds.clear();
    isSelectionMode.value = false;
  }

  Future<void> toggleSpecialForSelected() async {
    if (selectedProductIds.isEmpty) return;

    final selectedProducts = recentProducts
        .where((product) => selectedProductIds.contains(product.productId))
        .toList();

    final currentSpecialCount = selectedProducts
        .where((product) => product.isSpecialItem == true)
        .length;
    final willBeSpecial =
        currentSpecialCount < (selectedProducts.length / 2);

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Toggle Special status'),
        content: Text(
          'Are you sure you want to '
              '${willBeSpecial ? 'mark as Special' : 'remove from Special'} '
              '${selectedProductIds.length} selected product(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(willBeSpecial ? 'Mark Special' : 'Remove Special'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await firestoreService.toggleProductsSpecial(
        selectedProductIds.toList(),
        willBeSpecial,
      );

      recentProducts.assignAll(
        recentProducts.map((product) {
          if (selectedProductIds.contains(product.productId)) {
            return product.copyWith(isSpecialItem: willBeSpecial);
          }
          return product;
        }),
      );
      Get.snackbar('Success', 'Special status updated');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to update special status',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      clearSelection();
    }
  }

  Future<void> copySelected() async {
    if (selectedProductIds.isEmpty) return;

    final selectedProducts = recentProducts
        .where((product) => selectedProductIds.contains(product.productId))
        .toList();

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Copy products?'),
        content: Text(
          'Duplicate ${selectedProductIds.length} selected product(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Copy'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final copied = await firestoreService.copyProducts(selectedProducts);
      recentProducts.insertAll(0, copied);
      Get.snackbar('Success', '${copied.length} product(s) copied');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to copy products',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      clearSelection();
    }
  }

  Future<void> deleteSelected() async {
    if (selectedProductIds.isEmpty) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete products?'),
        content: Text(
          'Permanently delete ${selectedProductIds.length} selected product(s)?',
          style: const TextStyle(color: Colors.red),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await firestoreService.softDeleteProducts(selectedProductIds.toList());
      recentProducts.removeWhere(
            (product) => selectedProductIds.contains(product.productId),
      );
      Get.snackbar('Deleted', 'Selected products removed');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to delete products',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      clearSelection();
    }
  }

  Future<void> logout(BuildContext context) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Yes', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (isClosed) return;
    if (!await SessionSignOut.run()) {
      Get.snackbar('Sign out failed', 'Please try again.');
      return;
    }
    Get.offAllNamed(AppRoutes.loginScreen);
  }

  Future<void> openGoogleMaps() async {
    final address = ShopGlobal.instance.address;
    if (address == null) return;

    final lat = address['latitude'];
    final lng = address['longitude'];
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      Get.snackbar('Error', 'Could not open maps');
    }
  }
}
