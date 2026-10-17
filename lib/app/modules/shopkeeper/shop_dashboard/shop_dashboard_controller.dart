// lib/modules/shopkeeper/dashboard/shop_dashboard_controller.dart
/*import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/hive_service.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/user_global.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';

class ShopDashboardController extends GetxController {
  StreamSubscription<DocumentSnapshot>? _shopSub;

  final shop = Rxn<ShopModel>();
  final recentProducts = <ProductModel>[].obs;
  final banners = <Map<String, dynamic>>[].obs;
  final totalProducts = 0.obs;
  final activeProducts = 0.obs;
  final outOfStock = 0.obs;
  final totalCategories = 0.obs;
  final isLoading = true.obs;
  final isShopOpen = false.obs;
  final nextOpenTime = "".obs;

  // Search functionality
  final isSearchOpen = false.obs;
  final searchController = TextEditingController();

  final selectedProductIds =
      <String>{}.obs; // Set of product IDs (use docId or unique id)
  final isSelectionMode = false.obs;
  final firestoreService = FirestoreService();

  @override
  void onInit() {
    super.onInit();
  }

  @override
  void onReady() {
    super.onReady();
    checkAndRedirectIfNoShop();

    listenToShop(); // 🔥 real-time shop updates
    loadShopAndData(); // 🔥 one-time product fetch
  }

  @override
  void onClose() {
    _shopSub?.cancel();
    searchController.dispose();
    super.onClose();
  }

  void checkAndRedirectIfNoShop() {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) {
      Get.toNamed(AppRoutes.createShop);
    }
  }

  ////---------------- The method will load only updated products after product update in the shop
  Future<void> listenToShop() async {
    try {
      isLoading.value = true;
      final shopId = UserGlobal.instance.shopId!;

      _shopSub = FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .snapshots()
          .listen((doc) {
            if (doc.exists) {
              final shopModel = ShopModel.fromMap(doc.data()!);

              shop.value = shopModel;

              isShopOpen.value = shopModel.isOpen ?? false;
              totalCategories.value = shopModel.shopCategories?.length ?? 0;

              final List<dynamic> bannerList = shopModel.banners ?? [];
              banners.assignAll(
                bannerList.map((url) => {'imageUrl': url as String}).toList(),
              );
            }
          });
    } catch (e) {
    /*  Get.snackbar(
        "Error",
        "Failed to load Shop data",
        backgroundColor: AppColors.error,
      );*/

    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadShopAndData() async {
    try {
      isLoading.value = true;
      final shopId = UserGlobal.instance.shopId!;

      final shopDoc =
          await FirebaseFirestore.instance
              .collection('shops')
              .doc(shopId)
              .get();

      if (shopDoc.exists) {
        final shopModel = ShopModel.fromMap(shopDoc.data()!);
        ShopGlobal.instance.setShop(shopModel);
        shop.value = shopModel;
        isShopOpen.value = shopModel.isOpen ?? false;
        totalCategories.value = shopModel.shopCategories?.length ?? 0;
        // === Load Banners from shop document (no separate collection) ===
        final List<dynamic> bannerList = shopModel.banners ?? [];
        banners.assignAll(
          bannerList.map((url) => {'imageUrl': url as String}).toList(),
        );
        await loadProducts();
      }
    } catch (e) {
    /*  Get.snackbar(
        "Error",
        "Failed to load Shop data",
        backgroundColor: AppColors.error,
      );*/

    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadProducts() async {
    try {
      final shopId = UserGlobal.instance.shopId!;
      final snapshot =
          await FirebaseFirestore.instance
              .collection('products')
              .where('shopId', isEqualTo: shopId)
              .orderBy('createdAt', descending: true)
              .limit(10)
              .get();

      recentProducts.assignAll(
        snapshot.docs.map((doc) => ProductModel.fromMap(doc.data())).toList(),
      );

      final allSnapshot =
          await FirebaseFirestore.instance
              .collection('products')
              .where('shopId', isEqualTo: shopId)
              .get();

      totalProducts.value = allSnapshot.size;
      activeProducts.value =
          allSnapshot.docs
              .where(
                (d) => (d['generalAttributes']?['inStock'] ?? false) == true,
              )
              .length;
      outOfStock.value = totalProducts.value - activeProducts.value;
    } catch (e) {
      print("Load products error: $e");
    }
  }

  Future<void> toggleShopOpen(bool value) async {
    try {
      isShopOpen.value = value;
      await FirebaseFirestore.instance
          .collection('shops')
          .doc(ShopGlobal.instance.shopId)
          .update({'isOpen': value});

      ShopGlobal.instance.updateIsOpen(value);

      Get.snackbar(
        "Success",
        value ? "Shop opened!" : "Shop closed",
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to update status",
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      isShopOpen.value = !value; // Revert if error
      ShopGlobal.instance.updateIsOpen(!value);
    }
  }

  Future<void> logout(BuildContext context) async {
    Get.dialog(
      AlertDialog(
        title: const Text("Logout?"),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(onPressed: Get.back, child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await FirebaseAuthService().logout();

              UserGlobal.instance.clear();
              ShopGlobal.instance.clear();
              await HiveService.clearCustomer();
              await HiveService.clearShopkeeper();
              Get.offAllNamed(AppRoutes.loginScreen);
            },
            child: const Text("Yes", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void openGoogleMaps() async {
    final address = ShopGlobal.instance.address;
    if (address != null) {
      final lat = address['latitude'];
      final lng = address['longitude'];
      final url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        Get.snackbar("Error", "Could not open maps");
      }
    }
  }

  Future<void> refreshData() async {
    await loadShopAndData();
  }

  int get allProductLimit => shop.value?.categoryLimits['All'] ?? 0;

  bool get canAddProduct {
    final limit = allProductLimit;
    return limit <= 0 || totalProducts.value < limit;
  }

  Future<void> openAddProduct() async {
    // Refresh count before deciding, so the package limit is not checked
    // against stale dashboard data.
    await loadProducts();
    final limit = allProductLimit;

    if (limit > 0 && totalProducts.value >= limit) {
      Get.snackbar(
        'Product limit reached',
        'Your active package allows $limit products. Upgrade your plan or delete an existing product before adding another.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    Get.toNamed(AppRoutes.addProduct);
  }

  void toggleSelection(String productId) {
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

    final selectedProducts =
        recentProducts
            .where((p) => selectedProductIds.contains(p.productId))
            .toList();

    final currentSpecialCount =
        selectedProducts.where((p) => p.isSpecialItem == true).length;
    final willBeSpecial = currentSpecialCount < (selectedProducts.length / 2);

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text("Toggle Special Status"),
        content: Text(
          "Are you sure you want to ${willBeSpecial ? "mark as Special" : "remove from Special"} "
          "${selectedProductIds.length} product${selectedProductIds.length > 1 ? 's' : ''}?",
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(
              willBeSpecial ? "Mark Special" : "Remove Special",
              style: TextStyle(color: Colors.amber.shade700),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await firestoreService.toggleProductsSpecial(
        selectedProductIds.toList(),
        willBeSpecial,
      );

      // Update local list
      final updated =
          recentProducts.map((p) {
            if (selectedProductIds.contains(p.productId)) {
              return p.copyWith(isSpecialItem: willBeSpecial);
            }
            return p;
          }).toList();

      recentProducts.assignAll(updated);

      Get.snackbar(
        "Success",
        "Special status updated for ${selectedProductIds.length} items",
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to update special status",
        backgroundColor: AppColors.error,
      );
    } finally {
      clearSelection();
    }
  }

  Future<void> copySelected() async {
    if (selectedProductIds.isEmpty) return;

    final selectedProducts =
        recentProducts
            .where((p) => selectedProductIds.contains(p.productId))
            .toList();

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text("Copy Products"),
        content: Text(
          "Duplicate ${selectedProductIds.length} product${selectedProductIds.length > 1 ? 's' : ''}?",
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text("Copy"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final copied = await firestoreService.copyProducts(selectedProducts);
      recentProducts.addAll(copied);
      recentProducts.refresh();

      Get.snackbar(
        "Success",
        "${copied.length} product${copied.length > 1 ? 's' : ''} copied successfully",
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to copy products",
        backgroundColor: AppColors.error,
      );
    } finally {
      clearSelection();
    }
  }

  Future<void> deleteSelected() async {
    if (selectedProductIds.isEmpty) return;

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text("Delete Products?"),
        content: Text(
          "Permanently delete ${selectedProductIds.length} product${selectedProductIds.length > 1 ? 's' : ''}?\n"
          "This action cannot be undone.",
          style: TextStyle(color: Colors.red.shade700),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await firestoreService.softDeleteProducts(selectedProductIds.toList());

      recentProducts.removeWhere(
        (p) => selectedProductIds.contains(p.productId),
      );

      Get.snackbar(
        "Deleted",
        "${selectedProductIds.length} product${selectedProductIds.length > 1 ? 's' : ''} removed",
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to delete products",
        backgroundColor: AppColors.error,
      );
    } finally {
      clearSelection();
    }
  }
}
*/
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_collection_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/hive_service.dart';
import '../../../data/services/shop_collection_service.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/user_global.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';

class ShopDashboardController extends GetxController {
  StreamSubscription<DocumentSnapshot>? _shopSub;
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
    if (_activationPromptRunning || isClosed) return;
    _activationPromptRunning = true;
    try {
      // Shop ID and route/dialog state can lag behind dashboard onReady.
      String? shopId;
      for (var attempt = 0; attempt < 35 && !isClosed; attempt++) {
        shopId = UserGlobal.instance.shopId;
        if (shopId != null && shopId.isNotEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (isClosed || shopId == null || shopId.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('shop_activation_guide_$shopId') != true ||
          _activationRemindedLaterThisSession.contains(shopId)) return;

      // First show the creation confirmation, THEN the not-live reminder.
      if (prefs.getBool('shop_creation_confirmation_$shopId') == true) {
        for (var attempt = 0; attempt < 40 && !isClosed; attempt++) {
          if (Get.isDialogOpen != true) break;
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
        if (isClosed) return;
         // ================================
// SHOP CREATED - TWO STEP POPUP
// ================================

        bool showSecondPopup = false;

        final bool? goAhead = await Get.dialog<bool>(
          StatefulBuilder(
            builder: (context, setDialogState) {
              return PopScope(
                canPop: false,
                child: AlertDialog(
                  backgroundColor: Colors.white,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),

                  // ======================
                  // POPUP TITLE
                  // ======================

                  title: showSecondPopup
                      ? const Row(
                    children: [
                      Icon(
                        Icons.yard,
                        color: Colors.green,
                        size: 28,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Your Shop Is Not Live Yet!",
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  )
                      : const Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 30,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Shop Is Created!",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // ======================
                  // POPUP CONTENT
                  // ======================

                  content: SingleChildScrollView(
                    child: showSecondPopup

                    // SECOND POPUP
                        ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Let them explore your shop  ",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        SizedBox(height: 18),

                        Text(
                          "Follow these steps to make your shop "
                              "available to the world:",
                          style: TextStyle(fontSize: 14),
                        ),

                        SizedBox(height: 16),

                        Text(
                          "1. Set up your shop and decide how many "
                              "product spaces you need.",
                        ),

                        SizedBox(height: 12),

                        Text(
                          "2. Add your products and prepare your "
                              "shop for customers.",
                        ),

                        SizedBox(height: 12),

                        Text(
                          "3. Click the three dots (⋮) "
                              "at the top corner.",
                        ),

                        SizedBox(height: 12),

                        Text(
                          "4. Browse to Plans & Recharges.",
                        ),

                        SizedBox(height: 12),

                        Text(
                          "5. Select the accurate package "
                              "that suits your business needs "
                              "and complete the recharge.",
                        ),

                        SizedBox(height: 12),

                        Text(
                          "6. Make your shop live so people "
                              "who need your products can "
                              "discover and connect with you.",
                        ),

                        SizedBox(height: 22),

                        Text(
                          "🌍 Give the universe what you've got. "
                              "Solve people's problems with "
                              "your presence.",
                          style: TextStyle(
                            color: Color(0xFF17352D),
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    )

                    // FIRST POPUP
                        : const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(height: 10),

                        Text(
                          "Congratulations! Your shop has "
                              "been created successfully.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),

                        SizedBox(height: 10),
                      ],
                    ),
                  ),

                  // ======================
                  // POPUP BUTTONS
                  // ======================

                  actions: showSecondPopup

                  // SECOND POPUP BUTTONS
                      ? [
                    /*TextButton(
                      onPressed: () {
                        Get.back(result: false);
                      },
                      child: const Text(
                        "REMIND LATER",
                        style: TextStyle(
                          color: Colors.grey,
                        ),
                      ),
                    ),*/

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        const Color(0xFF17352D),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Get.back(result: true);
                      },
                      child: const Text("OK"),
                    ),
                  ]

                  // FIRST POPUP BUTTON
                      : [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                        const Color(0xFF17352D),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {

                        // Switch to second popup directly.
                        setDialogState(() {
                          showSecondPopup = true;
                        });
                      },
                      child: const Text("CONTINUE"),
                    ),
                  ],
                ),
              );
            },
          ),
          barrierDismissible: false,
        );

// goAhead == true  -> GO AHEAD clicked
// goAhead == false -> REMIND LATER clicked
        await prefs.remove('shop_creation_confirmation_$shopId');
      }
      if (isClosed || _activationRemindedLaterThisSession.contains(shopId)) return;
      for (var attempt = 0; attempt < 40 && !isClosed; attempt++) {
        if (Get.isDialogOpen != true && Get.context != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (isClosed || Get.context == null) return;
      // Persistent TOP notice; buttons are the only dismissal path.
      Get.rawSnackbar(
        snackPosition: SnackPosition.TOP,
        isDismissible: false,
        duration: const Duration(days: 365),
        backgroundColor: const Color(0xFF17352D),
        margin: const EdgeInsets.all(12),
        borderRadius: 14,
        titleText: const Text('Your shop is not live yet',
            style: TextStyle(color: Colors.white, fontSize: 17,
                fontWeight: FontWeight.bold)),
        messageText: const Text(
          'Choose a plan and recharge to make your shop visible to customers.',
          style: TextStyle(color: Colors.white),
        ),
        mainButton: Row(mainAxisSize: MainAxisSize.min, children: [
          TextButton(
            onPressed: () {
              _activationRemindedLaterThisSession.add(shopId!);
              Get.closeCurrentSnackbar();
              activationGuideStep.value = 0;
            },
            child: const Text('REMIND LATER',
                style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () {
              Get.closeCurrentSnackbar();
              activationGuideStep.value = 1;
            },
            child: const Text('GO AHEAD',
                style: TextStyle(color: Color(0xFF72F5B7),
                    fontWeight: FontWeight.bold)),
          ),
        ]),
      );
    } finally {
      _activationPromptRunning = false;
    }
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
    checkAndRedirectIfNoShop();
    listenToShop();
    watchCollections();
    loadShopAndData();
    _maybeShowActivationGuide();
  }

  @override
  void onClose() {
    _shopSub?.cancel();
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

  Future<void> listenToShop() async {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;

    await _shopSub?.cancel();
    _shopSub = FirebaseFirestore.instance
        .collection('shops')
        .doc(shopId)
        .snapshots()
        .listen(
          (doc) {
        if (!doc.exists || doc.data() == null) return;

        final shopModel = ShopModel.fromMap(doc.data()!);
        shop.value = shopModel;
        ShopGlobal.instance.setShop(shopModel);
        isShopOpen.value = shopModel.isOpen ?? false;
        totalCategories.value = shopModel.shopCategories?.length ?? 0;
        _assignBanners(shopModel.banners ?? const []);
      },
      onError: (_) {
        Get.snackbar(
          'Error',
          'Could not listen for shop updates',
          backgroundColor: AppColors.error,
          colorText: Colors.white,
        );
      },
    );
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

  Future<void> loadShopAndData() async {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;

    try {
      isLoading.value = true;

      final shopDoc = await FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .get();

      if (!shopDoc.exists || shopDoc.data() == null) return;

      final shopModel = ShopModel.fromMap(shopDoc.data()!);
      ShopGlobal.instance.setShop(shopModel);
      shop.value = shopModel;
      isShopOpen.value = shopModel.isOpen ?? false;
      totalCategories.value = shopModel.shopCategories?.length ?? 0;
      _assignBanners(shopModel.banners ?? const []);

      await loadProducts();
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to load shop data',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _assignBanners(List<dynamic> values) {
    banners.assignAll(
      values
          .where((value) => value != null && value.toString().isNotEmpty)
          .map((value) => <String, dynamic>{'imageUrl': value.toString()}),
    );
  }

  Future<void> loadProducts() async {
    final shopId = UserGlobal.instance.shopId;
    if (shopId == null || shopId.isEmpty) return;

    try {
      // Do not limit this query to 10. The new dashboard builds one horizontal
      // section per real category, so it needs the full shop catalogue.
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .where('shopId', isEqualTo: shopId)
          .orderBy('createdAt', descending: true)
          .get();

      recentProducts.assignAll(
        snapshot.docs.map((doc) => ProductModel.fromMap(doc.data())),
      );

      totalProducts.value = snapshot.size;
      activeProducts.value = snapshot.docs.where((doc) {
        return doc.data()['generalAttributes']?['inStock'] == true;
      }).length;
      outOfStock.value = totalProducts.value - activeProducts.value;
    } catch (error) {
      debugPrint('Load products error: $error');
      Get.snackbar(
        'Error',
        'Failed to load products',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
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

  int get allProductLimit => shop.value?.categoryLimits['All'] ?? 0;

  bool get canAddProduct {
    final limit = allProductLimit;
    return limit <= 0 || totalProducts.value < limit;
  }

  Future<void> openAddProduct() async {
    await loadProducts();
    final limit = allProductLimit;

    if (limit > 0 && totalProducts.value >= limit) {
      Get.snackbar(
        'Product limit reached',
        'Your active package allows $limit products. Upgrade your plan or '
            'delete an existing product before adding another.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    Get.toNamed(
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
          .doc(product.productId)
          .update({
        'collectionId': _nullableCollectionId(collectionId),
        'subCollectionId': _nullableCollectionId(subCollectionId),
        'thirdCollectionId': _nullableCollectionId(thirdCollectionId),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await loadProducts();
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

    await FirebaseAuthService().logout();
    UserGlobal.instance.clear();
    ShopGlobal.instance.clear();
    await HiveService.clearCustomer();
    await HiveService.clearShopkeeper();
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
