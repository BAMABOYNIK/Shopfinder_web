import 'package:flutter/foundation.dart';
import '../../../widgets/web_product_crop_dialog.dart';
import '../../../widgets/product_video_recorder.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/add_product/add_product_controller.dart
import '../../../data/models/shop_category_request.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../utils/image_crop_helper.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_collection_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/product_quota_service.dart';
import '../widgets/product_limit_dialog.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/shop_collection_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/product_video_service.dart';

class AddProductController extends GetxController {
  final String _shopId = ShopGlobal.instance.shopId;
  bool get _activeShop => !isClosed && validDocumentId(_shopId) &&
      _shopId == ShopGlobal.instance.shopId && _shopId == UserGlobal.instance.shopId;

  final formKey = GlobalKey<FormState>();
  final RxBool isLoading = false.obs; // Now accepts RxBool instead of bool
  final ImagePicker picker = ImagePicker();

  // General Fields
  final productName = TextEditingController();
  final brand = TextEditingController();
  final weight = TextEditingController();
  final unit = TextEditingController();
  final description = TextEditingController();
  final expiryDate = TextEditingController();
  final mrp = TextEditingController();
  final sellingPrice = TextEditingController();
  final inStock = true.obs;
  final isSpecialItem = false.obs;

  // Dynamic Category Fields
  final selectedCategory = Rxn<Map<String, dynamic>>();
  // Keep removed fields alive until their widgets have unmounted.
  final _ownedFields = <TextEditingController>{};
  TextEditingController newAttributeField() {
    final field = TextEditingController();
    _ownedFields.add(field);
    return field;
  }

  final categorySpecific = <String, dynamic>{}.obs; // Must trigger rebuild

  // Shop-specific merchandising collections created by each shopkeeper.
  final shopCollections = <ShopCollectionModel>[].obs;
  final selectedCollection = Rxn<ShopCollectionModel>();
  final selectedSubCollection = Rxn<ShopCollectionModel>();
  final selectedThirdCollection = Rxn<ShopCollectionModel>();
  final collectionsLoading = false.obs;
  final ShopCollectionService _collectionService = ShopCollectionService();
  bool _collectionsInitialized = false;
  String _requestedCollectionId = '';
  String _requestedSubCollectionId = '';
  String _requestedThirdCollectionId = '';

  // Images
  final mainImage = Rxn<XFile>();
  final galleryImages = <XFile>[].obs;

  // Optional 20-second product preview, at most one per product.
  final selectedVideo = Rxn<XFile>();
  final currentVideoUrl = ''.obs;
  final videoUsed = 0.obs;
  final videoLimit = 0.obs;
  final videoBusy = false.obs;
  int get videoRemaining => (videoLimit.value - videoUsed.value).clamp(0, videoLimit.value).toInt();
  bool get canAddVideo => currentVideoUrl.value.isNotEmpty ||
      videoUsed.value < videoLimit.value;

  Future<void> loadVideoQuota() async {
    final shopId = ShopGlobal.instance.shopId;
    if (!_activeShop) return;
    try {
      final quota = await ProductVideoService.getQuota(shopId);
      videoUsed.value = quota.used;
      videoLimit.value = quota.limit;
    } catch (e) {
      debugPrint('Could not load product video quota: $e');
    }
  }

  Future<void> pickProductVideo(ImageSource source) async {
    if (!canAddVideo) {
      Get.snackbar('Video slots full',
          'Your package has no free video slots. Delete a video or upgrade.');
      return;
    }
    try {
      // Camera implementations that support maxDuration stop at 20 seconds.
      // Browser camera/file pickers may ignore the hint, so duration is also
      // checked below and again immediately before product submission.
      final picked = kIsWeb && source == ImageSource.camera
          ? await recordProductVideo(Get.context ?? (throw StateError('Product form is no longer open.')))
          : await picker.pickVideo(
              source: source,
              maxDuration: ProductVideoService.maxDuration,
            );
      if (picked == null) return;
      await ProductVideoService.validateLocal(picked);
      selectedVideo.value = picked;
      Get.snackbar('Video selected', 'Video accepted (20 seconds maximum).',
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');
      Get.snackbar(message.contains('Maximum allowed is 20 seconds')
          ? 'Video is longer than 20 seconds'
          : 'Video not accepted', message,
          duration: const Duration(seconds: 6),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade50);
    }
  }

  Future<bool> _validateVideoBeforeSubmit() async {
    final file = selectedVideo.value;
    if (file == null) return true;
    try {
      await ProductVideoService.validateLocal(file);
      return true;
    } catch (e) {
      Get.snackbar('Video not accepted',
          e.toString().replaceFirst('Exception: ', ''),
          duration: const Duration(seconds: 6),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade50);
      return false;
    }
  }

  /// Explicitly save the recorded/selected video. New products must be created
  /// first because the video backend requires an existing product ID.
  Future<void> saveRecordedVideo() async {
    if (selectedVideo.value == null || videoBusy.value || isLoading.value) return;
    if (!isEditMode.value) {
      await submitProduct();
      return;
    }
    videoBusy.value = true;
    try {
      final saved = await _saveSelectedVideo(productId);
      if (saved) {
        Get.snackbar('Video saved', 'Your product video has been saved.');
      }
    } finally {
      videoBusy.value = false;
    }
  }

  Future<void> deleteProductVideo() async {
    final id = originalProduct?.productId;
    final shopId = ShopGlobal.instance.shopId;
    if (!_activeShop || id == null || !validDocumentId(id)) return;
    videoBusy.value = true;
    try {
      await ProductVideoService.remove(shopId: shopId, productId: id);
      currentVideoUrl.value = '';
      selectedVideo.value = null;
      await loadVideoQuota();
      Get.snackbar('Video deleted', 'Your product video slot is now available.');
    } catch (e) {
      Get.snackbar('Cannot delete video', e.toString());
    } finally {
      videoBusy.value = false;
    }
  }

  Future<bool> _saveSelectedVideo(String savedProductId) async {
    final video = selectedVideo.value;
    if (video == null) return true;
    if (!_activeShop || !validDocumentId(savedProductId)) return false;
    try {
      Get.snackbar('Uploading video','Keep this screen open until your video is saved.');
      currentVideoUrl.value = await ProductVideoService.save(
        shopId: ShopGlobal.instance.shopId,
        productId: savedProductId,
        file: video,
      );
      selectedVideo.value = null;
      await loadVideoQuota();
      return true;
    } catch (e) {
      Get.snackbar('Product saved, but video failed',
          '$e. Edit this product to retry the video.',
          duration: const Duration(seconds: 8),
          backgroundColor: Colors.orange.shade100);
      return false;
    }
  }


  ////-----------for UPDATE CODE-------------///////////

  late String productId;
  ProductModel? originalProduct;
  final currentMainImageUrl = ''.obs;
  final currentGalleryUrls = <String>[].obs;

  final isEditMode = false.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is ProductModel) {
      isEditMode.value = true;
      originalProduct = args;
      productId = args.productId;
      _populateFields();
    } else if (args is Map) {
      // Context-aware add: when opened from a collection on the dashboard,
      // automatically place the new product in that collection path.
      _requestedCollectionId = args['collectionId']?.toString() ?? '';
      _requestedSubCollectionId = args['subCollectionId']?.toString() ?? '';
      _requestedThirdCollectionId =
          args['thirdCollectionId']?.toString() ?? '';
    }
    loadShopCollections();
    loadVideoQuota();
  }


  Future<bool> _canCreateAnotherProduct() async {
    final shopId = ShopGlobal.instance.shopId;
    if (!_activeShop) return false;

    try {
      final shopDoc = await FirebaseFirestore.instance
          .collection('shops').doc(shopId)
          .get(const GetOptions(source: Source.server));
      if (!shopDoc.exists || shopDoc.data() == null) {
        throw StateError('Shop not found');
      }
      final quota = ShopProductQuota.fromShopData(shopDoc.data()!);
      final used = await quota.usageIfPossiblyFull(shopId,shopDoc.data());
      if (!_activeShop) return false;
      if (used != null && used >= quota.limit) {
        await showProductLimitDialog(shopId: shopId, used: used, quota: quota);
        return false;
      }
      return true;
    } catch (error) {
      Get.snackbar('Unable to check product limit',
          'Check your connection and try again.',
          backgroundColor: Colors.red, colorText: Colors.white);
      return false;
    }
  }

  void removeExistingGalleryImage(int index) {
    currentGalleryUrls.removeAt(index);
  }

  void clearMainImage() {
    mainImage.value = null;
    currentMainImageUrl.value = '';
  }

  void _populateFields() async {
    try {
      productName.text = originalProduct!.productName ?? '';
      final categories = ShopGlobal.instance.shopCategories ?? const <Map<String, dynamic>>[];
      selectedCategory.value = categories.firstWhereOrNull(
        (cat) => ShopCategoryRequest.matches(cat, originalProduct!.categoryId),
      );

      // General attributes
      final gen = originalProduct!.generalAttributes ?? <String, dynamic>{};
      brand.text = gen['brand']?.toString() ?? '';
      weight.text = gen['weight']?.toString() ?? '';
      unit.text = gen['unit']?.toString() ?? '';
      description.text = originalProduct!.description ?? '';
      expiryDate.text = gen['expiryDate']?.toString() ?? '';
      mrp.text = gen['mrp']?.toString() ?? '';
      sellingPrice.text = gen['sellingPrice']?.toString() ?? '';
      inStock.value = gen['inStock'] != false;
      isSpecialItem.value = originalProduct!.isSpecialItem ?? false;

      currentMainImageUrl.value = originalProduct!.mainImage ?? '';
      currentGalleryUrls.assignAll(originalProduct!.galleryImages ?? const <String>[]);
      currentVideoUrl.value = originalProduct!.videoUrl ?? '';

      // Category specific
      final categoryId = selectedCategory.value?['categoryId'];
      if (categoryId is! String || categoryId.isEmpty) return;
      _loadCategoryFields(categoryId);
      final spec = originalProduct!.categorySpecificAttributes ?? <String, dynamic>{};
      for (var entry in spec.entries) {
        final key = entry.key;
        final val = entry.value;
        if (categorySpecific[key] is RxList<String>) {
          (categorySpecific[key] as RxList<String>).assignAll(
            (val as List).map((e) => e.toString()),
          );
        } else if (categorySpecific[key] is TextEditingController) {
          (categorySpecific[key] as TextEditingController).text =
              val.toString();
        }
      }
    } finally {}
  }

  void _loadCategoryFields(String catId) {
    categorySpecific.clear();
    final fields = _getCategoryFields(catId);
    for (var field in fields) {
      if (_isArrayField(field)) {
        categorySpecific[field] = <String>[].obs;
      } else {
        categorySpecific[field] = newAttributeField();
      }
    }
  }

  ////-----------for UPDATE CODE-------------///////////

  Future<void> loadShopCollections() async {
    final shopId = ShopGlobal.instance.shopId;
    if (!_activeShop) return;

    try {
      collectionsLoading.value = true;
      final currentRootId = selectedCollection.value?.collectionId;
      final currentSubId = selectedSubCollection.value?.collectionId;
      final currentThirdId = selectedThirdCollection.value?.collectionId;
      final items = await _collectionService.getCollections(shopId);
      shopCollections.assignAll(items);
      if (_collectionsInitialized) {
        selectedCollection.value = _collectionById(currentRootId);
        selectedSubCollection.value = _collectionById(currentSubId);
        selectedThirdCollection.value = _collectionById(currentThirdId);
        _validateCollectionPath();
      } else {
        _restoreCollectionSelection();
        _collectionsInitialized = true;
      }
    } catch (e) {
      // Collections are optional, so product creation remains usable if loading fails.
      debugPrint('Failed to load shop collections: $e');
    } finally {
      collectionsLoading.value = false;
    }
  }

  List<ShopCollectionModel> get rootCollections {
    final items = shopCollections.where((item) => item.isRoot).toList();
    items.sort((a, b) {
      final sort = a.sortOrder.compareTo(b.sortOrder);
      return sort != 0
          ? sort
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  List<ShopCollectionModel> get availableSubCollections {
    final parentId = selectedCollection.value?.collectionId;
    if (parentId == null) return <ShopCollectionModel>[];
    final items = shopCollections
        .where((item) => item.parentCollectionId == parentId)
        .toList();
    items.sort((a, b) {
      final sort = a.sortOrder.compareTo(b.sortOrder);
      return sort != 0
          ? sort
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  List<ShopCollectionModel> get availableThirdCollections {
    final parentId = selectedSubCollection.value?.collectionId;
    if (parentId == null) return <ShopCollectionModel>[];
    final items = shopCollections
        .where((item) => item.parentCollectionId == parentId)
        .toList();
    items.sort((a, b) {
      final sort = a.sortOrder.compareTo(b.sortOrder);
      return sort != 0
          ? sort
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  void selectCollection(ShopCollectionModel? collection) {
    selectedCollection.value = collection;
    selectedSubCollection.value = null;
    selectedThirdCollection.value = null;
  }

  void selectSubCollection(ShopCollectionModel? subCollection) {
    selectedSubCollection.value = subCollection;
    selectedThirdCollection.value = null;
  }

  void selectThirdCollection(ShopCollectionModel? collection) {
    selectedThirdCollection.value = collection;
  }

  void selectCollectionById(String? collectionId) {
    if (collectionId == null || collectionId.isEmpty) {
      clearCollectionSelection();
      return;
    }
    selectCollection(_collectionById(collectionId));
  }

  void selectSubCollectionById(String? subCollectionId) {
    if (subCollectionId == null || subCollectionId.isEmpty) {
      selectedSubCollection.value = null;
      selectedThirdCollection.value = null;
      return;
    }
    final subCollection = _collectionById(subCollectionId);
    if (subCollection?.parentCollectionId ==
        selectedCollection.value?.collectionId) {
      selectSubCollection(subCollection);
    }
  }

  void selectThirdCollectionById(String? thirdCollectionId) {
    if (thirdCollectionId == null || thirdCollectionId.isEmpty) {
      selectedThirdCollection.value = null;
      return;
    }
    final third = _collectionById(thirdCollectionId);
    if (third?.parentCollectionId ==
        selectedSubCollection.value?.collectionId) {
      selectThirdCollection(third);
    }
  }

  void clearCollectionSelection() {
    selectedCollection.value = null;
    selectedSubCollection.value = null;
    selectedThirdCollection.value = null;
  }

  void _restoreCollectionSelection() {
    final original = originalProduct;
    final rootId = original?.collectionId ?? _requestedCollectionId;
    final subId = original?.subCollectionId ?? _requestedSubCollectionId;
    final thirdId =
        original?.thirdCollectionId ?? _requestedThirdCollectionId;

    selectedCollection.value = _collectionById(rootId);
    selectedSubCollection.value = _collectionById(subId);
    selectedThirdCollection.value = _collectionById(thirdId);
    _validateCollectionPath();
  }

  void _validateCollectionPath() {
    if (selectedSubCollection.value?.parentCollectionId !=
        selectedCollection.value?.collectionId) {
      selectedSubCollection.value = null;
      selectedThirdCollection.value = null;
      return;
    }
    if (selectedThirdCollection.value?.parentCollectionId !=
        selectedSubCollection.value?.collectionId) {
      selectedThirdCollection.value = null;
    }
  }

  ShopCollectionModel? _collectionById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final item in shopCollections) {
      if (item.collectionId == id) return item;
    }
    return null;
  }

  Map<String, String> get _dashboardCollectionArguments => {
        if (selectedCollection.value != null)
          'collectionId': selectedCollection.value!.collectionId,
        if (selectedSubCollection.value != null)
          'subCollectionId': selectedSubCollection.value!.collectionId,
        if (selectedThirdCollection.value != null)
          'thirdCollectionId': selectedThirdCollection.value!.collectionId,
      };

  // Shop Categories
  List<Map<String, dynamic>> get shopCategories =>
      ShopGlobal.instance.shopCategories ?? [];

  void onCategorySelected(Map<String, dynamic> cat) {
    selectedCategory.value = cat;
    categorySpecific.clear();

    final fields = _getCategoryFields(cat['categoryId'] as String);
    for (var field in fields) {
      if (_isArrayField(field)) {
        categorySpecific[field] = <String>[].obs;
      } else {
        categorySpecific[field] = newAttributeField();
      }
    }
    categorySpecific.refresh(); // THIS IS THE FIX!
  }

  List<String> _getCategoryFields(String catId) {
    final Map<String, List<String>> fields = {
      // 1. General Store / Kirana
      'CAT_000001': [],

      // 2. Supermarket / Grocery
      'CAT_000002': ['shelfLife'],

      // 3. Dairy & Milk Products
      'CAT_000003': ['fatPercentage', 'milkType', 'quantity'],

      // 4. Bakery & Sweets
      'CAT_000004': ['ingredients', 'shelfLife'],

      // 5. Fruits & Vegetables
      'CAT_000005': ['freshnessLevel'],

      // 6. Meat & Chicken
      'CAT_000006': ['cutType', 'freshness'],

      // 7. Fish Market
      'CAT_000007': ['fishType', 'cutType'],

      // 8. Medical / Pharmacy
      'CAT_000008': ['dosage'],

      // 9. Stationery & Books
      'CAT_000009': ['pages', 'author'],

      // 10. Hardware / Electrical
      'CAT_000010': ['watt', 'voltage'],

      // 11. Mobile & Electronics
      'CAT_000011': ['model', 'warranty', 'color', 'battery'],

      // 12. Clothing & Garments
      'CAT_000012': ['sizes', 'colors', 'material'],

      // 13. Pan Tapri / Cigarette
      'CAT_000013': ['packSize'],

      // 14. Tea & Coffee Stall
      'CAT_000014': ['cupSize', 'temperature'],

      // 15. Snacks & Fast Food
      'CAT_000015': ['spiceLevel', 'portionSize'],

      // 16. Cosmetic & Beauty
      'CAT_000016': ['shades', 'skinType'],

      // 17. Home & Kitchen Appliances
      'CAT_000017': ['warranty', 'color'],

      // 18. Footwear Shop
      'CAT_000018': ['sizes', 'colors', 'material'],

      // 19. Toys & Gift Shop
      'CAT_000019': ['ageGroup', 'material'],

      // 20. Flower Shop
      'CAT_000020': ['flowerType', 'freshness'],

      // 21. Jewelry & Accessories
      'CAT_000021': ['material', 'purity'],

      // 22. Pet Food & Pet Care
      'CAT_000022': ['petType'],

      // 23. Dry Fruits Store
      'CAT_000023': ['origin'],

      // 24. Auto Parts & Bike Accessories
      'CAT_000024': ['vehicleModel'],

      // 25. Printing & Xerox
      'CAT_000025': ['paperType', 'size'],

      // 26. Sweet Corn / Juice
      'CAT_000026': ['cupSize', 'sweetness'],

      // 27. Ice Cream & Frozen Foods
      'CAT_000027': ['flavor', 'packSize'],

      // 28. Furniture Shop
      'CAT_000028': ['material', 'size', 'color'],

      // 29. Organic Store
      'CAT_000029': ['organicCertificate'],

      // 30. LPG / Gas Agency
      'CAT_000030': ['cylinderSize', 'refillType'],
    };

    return fields[catId] ?? [];
  }

  void removeField(String key) {
    categorySpecific.remove(key);
    categorySpecific.refresh();
  }

  bool _isArrayField(String field) {
    return ['sizes', 'colors', 'shades', 'ingredients'].contains(field);
  }

  void addArrayItem(String field) {
    (categorySpecific[field] as RxList<String>).add('');
    categorySpecific.refresh(); // Trigger UI update
  }

  void removeArrayItem(String field, int index) {
    (categorySpecific[field] as RxList<String>).removeAt(index);
    categorySpecific.refresh(); // Trigger UI update
  }

  // Toggle & Checkbox — NOW LIVE UPDATE
  void toggleInStock(bool value) {
    inStock.value = value;
  }

  void toggleSpecialItem(bool? value) => isSpecialItem.value = value ?? false;

  // Image Pickers
  Future<XFile?> _prepareProductImage(XFile picked) async {
    if (!kIsWeb) return ImageCropHelper.cropProductImage(picked);
    final context = Get.context;
    if (context == null || !context.mounted) {
      Get.snackbar('Image selection failed', 'Please reopen Add Product.');
      return null;
    }
    return showWebProductCropDialog(context, picked);
  }

  Future<void> pickMainImage() async {
    try {
      final picked = await picker.pickImage(
          source: ImageSource.gallery, imageQuality: 90);
      if (picked == null) return;
      final selected = await _prepareProductImage(picked);
      if (selected != null) mainImage.value = selected;
    } catch (e) {
      Get.snackbar('Image selection failed', '$e');
    }
  }

  Future<void> pickGallery() async {
    try {
      final remaining = (4 - galleryImages.length - currentGalleryUrls.length).clamp(0, 4).toInt();
      if (remaining == 0) {
        Get.snackbar('Gallery full', 'Maximum 4 gallery images allowed.');
        return;
      }
      final picked = await picker.pickMultiImage(imageQuality: 90);
      for (final image in picked.take(remaining)) {
        final selected = await _prepareProductImage(image);
        if (selected != null) galleryImages.add(selected);
      }
    } catch (e) {
      Get.snackbar('Gallery selection failed', '$e');
    }
  }

  Future<void> addProduct() async {
    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) return;
    if (!_activeShop || (isEditMode.value && !validDocumentId(productId))) {
      Get.snackbar('Shop unavailable', 'Reopen your shop and try again.');
      return;
    }
    if (!await _canCreateAnotherProduct() || !_activeShop) return;
    if (selectedCategory.value == null) {
      Get.snackbar("Error", "Please select a category");
      return;
    }
    if (mainImage.value == null) {
      Get.snackbar("Error", "Main image required");
      return;
    }
    if (isLoading.value || videoBusy.value) return;
    isLoading.value = true;

    try {
      if (!await _validateVideoBeforeSubmit() || !_activeShop) return;
      final String productId =
          await FirestoreService().generateUniqueProductId();

      if (!_activeShop) return;

      final mainUrl = await StorageService.uploadProductMainImage(
        mainImage.value!,
        productId,
      );
      if (!_activeShop) return;
      final galleryUrls = await StorageService.uploadBatch(
        galleryImages,
        (f) => StorageService.uploadProductGalleryImage(f, productId),
      );
      if (!_activeShop) return;

      final general = {
        'brand': brand.text,
        'weight': weight.text,
        'unit': unit.text,
        'description': description.text.trim(),
        'expiryDate': expiryDate.text,
        'mrp': double.tryParse(mrp.text) ?? 0.0,
        'sellingPrice': double.tryParse(sellingPrice.text) ?? 0.0,
        'inStock': inStock.value,
      };

      final specific = Map.fromEntries(
        categorySpecific.entries.map(
          (e) => MapEntry(
            e.key,
            e.value is TextEditingController
                ? (e.value as TextEditingController).text
                : e.value,
          ),
        ),
      );

      final product = ProductModel(
        productId: productId,
        shopId: ShopGlobal.instance.shopId,
        categoryId: selectedCategory.value!['categoryId'],
        collectionId: selectedCollection.value?.collectionId,
        subCollectionId: selectedSubCollection.value?.collectionId,
        thirdCollectionId: selectedThirdCollection.value?.collectionId,
        productName: productName.text.trim(),
        generalAttributes: general,
        categorySpecificAttributes: specific,
        mainImage: mainUrl,
        galleryImages: galleryUrls,
        isSpecialItem: isSpecialItem.value,
        createdAt: FieldValue.serverTimestamp(),
        isDeleted: false,
        updatedAt: FieldValue.serverTimestamp(),
      );

      await FirestoreService().createProduct(product);
      if (!_activeShop) return;
      final videoOk = await _saveSelectedVideo(productId);
      if (!_activeShop) return;
      if (videoOk) Get.snackbar("Success", "Product added!", backgroundColor: Colors.green);
      Get.offAllNamed(
        AppRoutes.shopDashboard,
        arguments: _dashboardCollectionArguments,
      );
    } catch (e) {
      Get.snackbar("Error", e is FirebaseFunctionsException
          ? (e.message ?? e.code)
          : e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> submitProduct() async {
    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) return;
    if (!_activeShop || (isEditMode.value && !validDocumentId(productId))) {
      Get.snackbar('Shop unavailable', 'Reopen your shop and try again.');
      return;
    }
    if (selectedCategory.value == null) {
      Get.snackbar("Error", "Please select a category");
      return;
    }
    if (mainImage.value == null && currentMainImageUrl.value.isEmpty) {
      Get.snackbar("Error", "Main image required");
      return;
    }

    if (isLoading.value || videoBusy.value) return;
    isLoading.value = true;

    try {
      if (!await _validateVideoBeforeSubmit() || !_activeShop) return;
      if (isEditMode.value) {
        // UPDATE existing product
        String? newMainUrl = currentMainImageUrl.value;
        List<String> newGalleryUrls = List.from(currentGalleryUrls);

        if (mainImage.value != null) {
          newMainUrl = await StorageService.uploadProductMainImage(
            mainImage.value!,
            productId,
          );
        }
        if (galleryImages.isNotEmpty) {
          final uploaded = await StorageService.uploadBatch(
            galleryImages,
            (f) => StorageService.uploadProductGalleryImage(f, productId),
          );
          if (!_activeShop) return;
          newGalleryUrls.addAll(uploaded);
        }

        if (!_activeShop) return;
        final updateData = {
          'productName': productName.text.trim(),
          'categoryId': selectedCategory.value!['categoryId'],
          'collectionId': selectedCollection.value?.collectionId,
          'subCollectionId': selectedSubCollection.value?.collectionId,
          'thirdCollectionId': selectedThirdCollection.value?.collectionId,
          'generalAttributes': {
            'brand': brand.text.trim(),
            'weight': weight.text.trim(),
            'unit': unit.text.trim(),
            'description': description.text.trim(),
            'expiryDate': expiryDate.text.trim(),
            'mrp': double.tryParse(mrp.text) ?? 0.0,
            'sellingPrice': double.tryParse(sellingPrice.text) ?? 0.0,
            'inStock': inStock.value,
          },
          'categorySpecificAttributes': Map.fromEntries(
            categorySpecific.entries.map(
              (e) => MapEntry(
                e.key,
                e.value is TextEditingController
                    ? (e.value as TextEditingController).text.trim()
                    : e.value,
              ),
            ),
          ),
          'mainImage': newMainUrl,
          'galleryImages': newGalleryUrls,
          'isSpecialItem': isSpecialItem.value,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        await FirestoreService().updateProduct(productId, updateData);
        if (!_activeShop) return;
        final videoOk = await _saveSelectedVideo(productId);
        if (!_activeShop) return;

        if (videoOk) Get.snackbar(
          "Success",
          "Product updated!",
          backgroundColor: Colors.green,
        );

        Get.offAllNamed(
        AppRoutes.shopDashboard,
        arguments: _dashboardCollectionArguments,
      );
      } else {
        // ====================== ADD MODE ======================
        if (!await _canCreateAnotherProduct() || !_activeShop) return;

        final String productId =
            await FirestoreService().generateUniqueProductId();

        if (!_activeShop) return;
        final mainUrl = await StorageService.uploadProductMainImage(
          mainImage.value!,
          productId,
        );
        if (!_activeShop) return;

        final galleryUrls = await StorageService.uploadBatch(
          galleryImages,
          (f) => StorageService.uploadProductGalleryImage(f, productId),
        );
        if (!_activeShop) return;

        final general = {
          'brand': brand.text.trim(),
          'weight': weight.text.trim(),
          'unit': unit.text.trim(),
          'description': description.text.trim(),
          'expiryDate': expiryDate.text.trim(),
          'mrp': double.tryParse(mrp.text) ?? 0.0,
          'sellingPrice': double.tryParse(sellingPrice.text) ?? 0.0,
          'inStock': inStock.value,
        };

        final specific = Map.fromEntries(
          categorySpecific.entries.map(
            (e) => MapEntry(
              e.key,
              e.value is TextEditingController
                  ? (e.value as TextEditingController).text.trim()
                  : e.value,
            ),
          ),
        );

        final product = ProductModel(
          productId: productId,
          shopId: ShopGlobal.instance.shopId,
          categoryId: selectedCategory.value!['categoryId'],
          collectionId: selectedCollection.value?.collectionId,
          subCollectionId: selectedSubCollection.value?.collectionId,
          thirdCollectionId: selectedThirdCollection.value?.collectionId,
          productName: productName.text.trim(),
          generalAttributes: general,
          categorySpecificAttributes: specific,
          mainImage: mainUrl,
          galleryImages: galleryUrls,
          isSpecialItem: isSpecialItem.value,
          createdAt: FieldValue.serverTimestamp(),
          isDeleted: false,
          updatedAt: FieldValue.serverTimestamp(),
        );

        await FirestoreService().createProduct(product);
        if (!_activeShop) return;
        final videoOk = await _saveSelectedVideo(productId);
        if (!_activeShop) return;
        if (videoOk) Get.snackbar(
          "Success",
          "Product added successfully!",
          backgroundColor: Colors.green,
        );
        Get.offAllNamed(
        AppRoutes.shopDashboard,
        arguments: _dashboardCollectionArguments,
      );
      }
    } catch (e) {
      Get.snackbar("Error", e is FirebaseFunctionsException
          ? (e.message ?? e.code)
          : e.toString(), backgroundColor: Colors.red);
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    productName.dispose();
    brand.dispose();
    weight.dispose();
    unit.dispose();
    description.dispose();
    expiryDate.dispose();
    mrp.dispose();
    sellingPrice.dispose();

    for (final field in _ownedFields) {
      field.dispose();
    }
    _ownedFields.clear();
    super.onClose();
  }
}
