import 'package:shopfinder/app/data/services/shop_hours.dart';
import 'dart:async';

import '../../../data/services/shop_catalogue.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_collection_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/customer_engagement_service.dart';
import '../../../data/services/shop_collection_service.dart';

class CustomersShopDetailsController extends GetxController {
  StreamSubscription<List<ShopCollectionModel>>? _collectionSub;

  final shop = Rxn<ShopModel>();
  final recentProducts = <ProductModel>[].obs;
  final shopCollections = <ShopCollectionModel>[].obs;
  final selectedCollectionId = ''.obs;
  final selectedSubCollectionId = ''.obs;
  final selectedThirdCollectionId = ''.obs;
  final banners = <String>[].obs;
  final totalProducts = 0.obs;
  final activeProducts = 0.obs;
  final outOfStock = 0.obs;
  final totalCategories = 0.obs;
  final isLoading = true.obs;
  final isShopOpen = false.obs;
  final nextOpenTime = "".obs;
  StreamSubscription<bool>? _followSub;
  final isFollowing = false.obs;
  final isFollowBusy = false.obs;

  // Search functionality
  final isSearchOpen = false.obs;
  final searchController = TextEditingController();

  final firestoreService = FirestoreService();
  final ShopCollectionService _collectionService = ShopCollectionService();
  final _engagement = CustomerEngagementService.instance;
  final RxString errorMessage = ''.obs;
  late final String? _shopId;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    final listedShop = args is ShopModel ? args : null;

    _shopId = listedShop?.shopId ??
        (args is String
            ? args
            : (args is Map ? args['shopId']?.toString() : null));

    _loadShopAndProducts(listedShop: listedShop);
   // _loadShopAndProducts();
  }

  @override
  void onClose() {
    _catalogue?.cancelled = true;
    _searchDelay?.cancel();
    _collectionSub?.cancel();
    searchController.dispose();
    _followSub?.cancel();
    super.onClose();
  }

 /* Future<void> _loadShopAndProducts() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // 1. Get shopId from navigation arguments. Accept both legacy raw ID
      // and the preferred {'shopId': id} map.
      final dynamic args = Get.arguments;
      final String? shopId = args is String
          ? args
          : (args is Map ? args['shopId']?.toString() : null);

      if (shopId == null || shopId.isEmpty) {
        errorMessage.value = "Shop ID not provided";
        return;
      }

      // 2. Load Shop Data using shopId
      final shopData = await firestoreService.getShop(shopId);
      if (shopData == null) {
        errorMessage.value = "Shop not found";
        return;
      }

      if (shopData.isDeleted == true || !shopData.hasActiveRecharge) {
        shop.value = null;
        recentProducts.clear();
        errorMessage.value = 'This shop is currently unavailable';
        return;
      }
*/
  Future<void> _loadShopAndProducts({ShopModel? listedShop}) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final shopId = _shopId;
      if (shopId == null || shopId.isEmpty) {
        errorMessage.value = 'Shop ID not provided';
        return;
      }

      final shopData = listedShop ?? await firestoreService.getShop(shopId);

      if (shopData == null) {
        shop.value = null;
        recentProducts.clear();
        errorMessage.value = 'Shop not found';
        return;
      }

      if (listedShop == null &&
          (shopData.isDeleted == true || !shopData.hasActiveRecharge)) {
        shop.value = null;
        recentProducts.clear();
        errorMessage.value = 'This shop is currently unavailable';
        return;
      }


      shop.value = shopData;
      isShopOpen.value = openAt(shopData.isOpen,shopData.weeklyTiming);
      totalCategories.value = shopData.shopCategories?.length ?? 0;
      _observeFollowState(shopData);
      banners.assignAll(shopData.banners ?? const <String>[]);
      _watchCollections(shopId);
      // 3. Load Products using shopId
      await _loadProducts(shopId);
    } catch (e) {
      errorMessage.value = "Failed to load shop data: $e";
      debugPrint("Load error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  ShopCatalogue? _catalogue;
  final featuredProducts = <ProductModel>[].obs;
  final hasMoreProducts = false.obs;
  final loadingProducts = false.obs;
  final productsFailed = false.obs;
  bool _searching = false;
  Timer? _searchDelay;

  void catalogueSearch(String value) {
    _searchDelay?.cancel();
    _searching = value.trim().isNotEmpty;
    if (_searching) {
      _searchDelay = Timer(const Duration(milliseconds: 300), () {
        if (hasMoreProducts.value) unawaited(loadMoreProducts());
      });
    }
  }

  Future<void> _loadProducts(String shopId) async {
    _catalogue?.cancelled = true;
    _catalogue = ShopCatalogue.firestore(shopId);
    recentProducts.clear();
    featuredProducts.clear();
    totalProducts.value = 0;
    activeProducts.value = 0;
    outOfStock.value = 0;
    hasMoreProducts.value = true;
    loadingProducts.value = false;
    await loadMoreProducts();
  }

  Future<void> loadMoreProducts() async {
    final page = _catalogue;
    if (page == null || page.cancelled || loadingProducts.value || !page.more) return;
    loadingProducts.value = true;
    productsFailed.value = false;
    bool scan() => page.needsFullScan || _searching || selectedCollectionId.value.isNotEmpty;
    try {
      do {
        await page.next(scanning: scan());
        if (page.cancelled) return;
        recentProducts.assignAll(page.items);
        featuredProducts.assignAll(page.featured);
        hasMoreProducts.value = page.more;
        final summary = page.summary;
        if (summary != null) {
          totalProducts.value = summary.total;
          activeProducts.value = summary.inStock;
          outOfStock.value = summary.total - summary.inStock;
        }
      } while (page.more && scan());
    } catch (error) {
      if (!page.cancelled) {
        productsFailed.value = true;
        debugPrint('Shop catalogue load failed: ${error.runtimeType}');
      }
    } finally {
      if (!page.cancelled) loadingProducts.value = false;
    }
  }

  void _watchCollections(String shopId) {
    _collectionSub?.cancel();
    _collectionSub = _collectionService.watchCollections(shopId).listen(
      (items) {
        shopCollections.assignAll(items.where((item) => item.isActive));
        _validateCollectionSelection();
      },
      onError: (Object error) {
        debugPrint('Customer collection stream error: $error');
      },
    );
  }

  List<ShopCollectionModel> get rootCollections {
    final items = shopCollections.where((item) => item.isRoot).toList();
    items.sort(_sortCollections);
    return items;
  }

  List<ShopCollectionModel> get selectedSubCollections {
    final rootId = selectedCollectionId.value;
    if (rootId.isEmpty) return <ShopCollectionModel>[];
    final items = shopCollections
        .where((item) => item.parentCollectionId == rootId)
        .toList();
    items.sort(_sortCollections);
    return items;
  }

  List<ShopCollectionModel> get selectedThirdCollections {
    final subId = selectedSubCollectionId.value;
    if (subId.isEmpty) return <ShopCollectionModel>[];
    final items = shopCollections
        .where((item) => item.parentCollectionId == subId)
        .toList();
    items.sort(_sortCollections);
    return items;
  }

  int _sortCollections(ShopCollectionModel a, ShopCollectionModel b) {
    final byOrder = a.sortOrder.compareTo(b.sortOrder);
    return byOrder != 0
        ? byOrder
        : a.name.toLowerCase().compareTo(b.name.toLowerCase());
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

  void selectCollection(String? collectionId) {
    selectedCollectionId.value = collectionId ?? '';
    if (selectedCollectionId.value.isNotEmpty) unawaited(loadMoreProducts());
    selectedSubCollectionId.value = '';
    selectedThirdCollectionId.value = '';
  }

  void selectSubCollection(String? subCollectionId) {
    selectedSubCollectionId.value = subCollectionId ?? '';
    selectedThirdCollectionId.value = '';
  }

  void selectThirdCollection(String? thirdCollectionId) {
    selectedThirdCollectionId.value = thirdCollectionId ?? '';
  }

  List<ProductModel> filterBySelectedCollection(
    Iterable<ProductModel> source,
  ) {
    final rootId = selectedCollectionId.value;
    final subId = selectedSubCollectionId.value;
    final thirdId = selectedThirdCollectionId.value;

    return source.where((product) {
      if (product.isDeleted == true) return false;
      if (rootId.isNotEmpty && product.collectionId != rootId) return false;
      if (subId.isNotEmpty && product.subCollectionId != subId) return false;
      if (thirdId.isNotEmpty && product.thirdCollectionId != thirdId) {
        return false;
      }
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

  Future<void> callShop() async {
    final phone = shop.value?.shopPhone?.trim() ?? '';
    if (phone.isEmpty) {
      Get.snackbar('Phone unavailable', 'This shop has not added a mobile number.');
      return;
    }
    final uri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(uri)) {
      Get.snackbar('Error', 'Could not open the phone dialer.');
    }
  }

  Future<void> emailShop() async {
    final email = shop.value?.email?.trim() ?? '';
    if (email.isEmpty) {
      Get.snackbar('Email unavailable', 'This shop has not added an email address.');
      return;
    }
    final uri = Uri(scheme: 'mailto', path: email);
    if (!await launchUrl(uri)) {
      Get.snackbar('Error', 'Could not open the email app.');
    }
  }

  Future<void> openGoogleMaps() async {
    final address = shop.value?.address;
    if (address == null) {
      Get.snackbar('Location unavailable', 'This shop has not added a location.');
      return;
    }

    final lat = address['latitude'];
    final lng = address['longitude'];
    Uri uri;
    if (lat != null && lng != null && lat.toString().isNotEmpty && lng.toString().isNotEmpty) {
      uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    } else {
      final query = [
        address['shopNo'],
        address['street'],
        address['area'],
        address['city'],
        address['pincode'],
      ].where((e) => e != null && e.toString().trim().isNotEmpty).join(', ');
      uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
    }

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      Get.snackbar('Error', 'Could not open maps.');
    }
  }


  bool get canFollowCurrentShop {
    final current = shop.value;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (current == null || uid == null) return current != null;
    return current.ownerId != uid;
  }

  void _observeFollowState(ShopModel shopData) {
    if (isClosed) return;
    _followSub?.cancel();
    isFollowing.value = false;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final id = shopData.shopId;
    if (uid == null || id.isEmpty || shopData.ownerId == uid) {
      isFollowing.value = false;
      return;
    }
    try {
      _followSub = _engagement.watchFollowingShop(id).listen((following) {
        if (!isClosed && shop.value?.shopId == id) isFollowing.value = following;
      }, onError: (Object error) => debugPrint('Follow status unavailable: ${error.runtimeType}'));
    } catch (error) {
      debugPrint('Follow status unavailable: ${error.runtimeType}');
    }
  }

  Future<void> toggleFollow() async {
    final current = shop.value;
    final shopId = current?.shopId;
    if (current == null || shopId == null || shopId.isEmpty || isFollowBusy.value) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      Get.snackbar('Sign in required', 'Please sign in to follow shops.');
      return;
    }
    if (current.ownerId == uid) return;

    isFollowBusy.value = true;
    try {
      if (isFollowing.value) {
        await _engagement.unfollowShop(shopId);
        isFollowing.value = false;
      } else {
        await _engagement.followShop(shopId, source: 'manual');
        isFollowing.value = true;
      }
    } catch (e) {
      Get.snackbar('Unable to update follow', 'Check your connection and sign-in, then try again.');
    } finally {
      isFollowBusy.value = false;
    }
  }

  Future<void> refreshData() async {
    await _loadShopAndProducts();
  }
}
