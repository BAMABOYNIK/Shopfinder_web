import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/create_shop/create_shop_controller.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/shop_model.dart';
import '../../../data/models/shop_category_request.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/location_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';

class CreateShopController extends GetxController {
  final currentStep = 0.obs;
  final isLoading = false.obs;
  final ImagePicker picker = ImagePicker();

  // Step 1 - Basic Info
  final shopName = TextEditingController();
  final shopPhone = TextEditingController();
  final shopEmail = TextEditingController();
  final shopDescription = TextEditingController();
  final useOther = false.obs;
  final otherName = TextEditingController();
  final subCategory = TextEditingController();

  // Step 2 - Categories
  final selectedCategories = <Map<String, dynamic>>[].obs;
  final allCategories = <Map<String, dynamic>>[].obs;

  // Step 3 - Address
  final shopNo = TextEditingController();
  final street = TextEditingController();
  final area = TextEditingController();
  final city = TextEditingController();
  final pincode = TextEditingController();
  final latitude = 0.0.obs;
  final longitude = 0.0.obs;

  // Step 4 - Images
  final logoFile = Rxn<XFile>(); // ← NOW OBSERVABLE
  final galleryFiles = <XFile>[].obs;
  final bannerFiles = <XFile>[].obs;

  // Step 5 - Timing
  final weeklyTiming = <String, Map<String, dynamic>>{}.obs;

  // Registered user contact details
  final registeredEmail = ''.obs;
  final registeredPhone = ''.obs;



  final phoneFocusNode = FocusNode();
  final emailFocusNode = FocusNode();

  final showPhoneSuggestion = false.obs;
  final showEmailSuggestion = false.obs;

  @override
  void onClose() {
    phoneFocusNode.dispose();
    emailFocusNode.dispose();

    shopName.dispose();
    shopPhone.dispose();
    shopEmail.dispose();
    shopDescription.dispose();
    subCategory.dispose();
    otherName.dispose();
    shopNo.dispose();
    street.dispose();
    area.dispose();
    city.dispose();
    pincode.dispose();

    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();

    loadRegisteredContactDetails();
    phoneFocusNode.addListener(() {
      if (phoneFocusNode.hasFocus &&
          shopPhone.text.trim().isEmpty &&
          registeredPhone.value.isNotEmpty) {
        showPhoneSuggestion.value = true;
      } else if (!phoneFocusNode.hasFocus) {
        showPhoneSuggestion.value = false;
      }
    });

    emailFocusNode.addListener(() {
      if (emailFocusNode.hasFocus &&
          shopEmail.text.trim().isEmpty &&
          registeredEmail.value.isNotEmpty) {
        showEmailSuggestion.value = true;
      } else if (!emailFocusNode.hasFocus) {
        showEmailSuggestion.value = false;
      }
    });

    loadCategories();
    initWeeklyTiming();
    getCurrentLocation();
  }

  void onPhoneChanged(String value) {
    // As soon as user starts entering another number,
    // hide the registered suggestion.
    showPhoneSuggestion.value =
        value.trim().isEmpty &&
            phoneFocusNode.hasFocus &&
            registeredPhone.value.isNotEmpty;
  }

  void onEmailChanged(String value) {
    showEmailSuggestion.value =
        value.trim().isEmpty &&
            emailFocusNode.hasFocus &&
            registeredEmail.value.isNotEmpty;
  }

  void useRegisteredPhone() {
    shopPhone.text = registeredPhone.value;
    showPhoneSuggestion.value = false;

    shopPhone.selection = TextSelection.fromPosition(
      TextPosition(offset: shopPhone.text.length),
    );
  }

  void useRegisteredEmail() {
    shopEmail.text = registeredEmail.value;
    showEmailSuggestion.value = false;

    shopEmail.selection = TextSelection.fromPosition(
      TextPosition(offset: shopEmail.text.length),
    );
  }

  void loadRegisteredContactDetails() {
    registeredEmail.value = UserGlobal.instance.email?.trim() ?? '';

    registeredPhone.value = _normalizePhone(
      UserGlobal.instance.phone?.trim() ?? '',
    );
  }

  String _normalizePhone(String value) {
    if (value.isEmpty || value == '+91') {
      return '';
    }

    // Your user registration currently saves phone as +91XXXXXXXXXX.
    // For shop registration we keep only the 10-digit number.
    if (value.startsWith('+91') && value.length > 3) {
      return value.substring(3);
    }

    return value;
  }

 /* void selectRegisteredPhone(bool selected) {
    useRegisteredPhone.value = selected;

    if (selected && registeredPhone.value.isNotEmpty) {
      shopPhone.text = registeredPhone.value;
    } else {
      shopPhone.clear();
    }
  }

  void selectRegisteredEmail(bool selected) {
    useRegisteredEmail.value = selected;

    if (selected && registeredEmail.value.isNotEmpty) {
      shopEmail.text = registeredEmail.value;
    } else {
      shopEmail.clear();
    }
  }*/

  void loadCategories() async {
    final categories = await FirestoreService().getAllCategories();
    print("data a ${categories}");
    allCategories.assignAll(
      categories.map((cat) {
        return {
          'categoryId': cat.categoryId,
          'categoryName': cat.name,
          'icon': cat.icon,
        };
      }).toList(),
    );
    print("All data a ${allCategories.length}");
  }

  void initWeeklyTiming() {
    final days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    for (var day in days) {
      weeklyTiming[day] = {
        'isClosed': day == 'sunday',
        'openTime': '09:00 AM',
        'closeTime': '10:00 PM',
      };
    }
  }

  Future<void> getCurrentLocation() async {
    try {
      final locationData = await LocationService.getCurrentLocation();
      latitude.value = locationData.latitude!;
      longitude.value = locationData.longitude!;

      // Optional: reverse geocode to fill area/city
    } catch (e) {
      Get.snackbar("Location Error", "Could not fetch location");
    }
  }

  Future<void> pickLogo() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 640,
      maxHeight: 640,
      imageQuality: 84,
    );
    if (picked != null) logoFile.value = picked;
    update();
  }

  Future<void> pickGalleryImages() async {
    final picked = await picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 82,
    );
    if (picked.isEmpty) return;
    final remaining = 5 - galleryFiles.length;
    if (remaining <= 0) {
      Get.snackbar("Limit reached", "You can add up to 5 gallery images");
      return;
    }
    galleryFiles.addAll(picked.take(remaining));
  }


  Future<void> pickBannerImages() async {
    final picked = await picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 82,
    );
    if (picked.isEmpty) return;

    final remaining = 5 - bannerFiles.length;
    if (remaining <= 0) {
      Get.snackbar("Limit reached", "You can add up to 5 shop banners");
      return;
    }
    bannerFiles.addAll(picked.take(remaining));
  }

  void removeBannerImage(int index) => bannerFiles.removeAt(index);

  // ADD THESE METHODS IN CreateShopController

  bool _validateStep1() {
    if (shopName.text.trim().isEmpty) {
      Get.snackbar(
        "Required",
        "Shop Name is required",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    if (shopPhone.text.trim().isEmpty || shopPhone.text.length < 10) {
      Get.snackbar(
        "Invalid",
        "Enter valid 10-digit phone number",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    return true;
  }

  bool _validateStep2() {
    if (useOther.value && (ShopCategoryRequest.clean(otherName.text).isEmpty ||
        ShopCategoryRequest.clean(otherName.text).length > 80)) {
      Get.snackbar('Shop type required', 'Enter a shop type of up to 80 characters.');
      return false;
    }
    if (!useOther.value && selectedCategories.isEmpty) {
      Get.snackbar(
        "Required",
        "Please select at least one category",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    return true;
  }

  bool _validateStep3() {
    if (shopNo.text.trim().isEmpty) {
      Get.snackbar(
        "Required",
        "Shop No / Building is required",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    if (street.text.trim().isEmpty) {
      Get.snackbar(
        "Required",
        "Street / Road is required",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    if (area.text.trim().isEmpty) {
      Get.snackbar(
        "Required",
        "Area is required",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    if (city.text.trim().isEmpty) {
      Get.snackbar(
        "Required",
        "City is required",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    if (pincode.text.trim().length != 6) {
      Get.snackbar(
        "Invalid",
        "Enter valid 6-digit pincode",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    if (latitude.value == 0.0 || longitude.value == 0.0) {
      Get.snackbar(
        "Location",
        "Please wait for location to be detected",
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return false;
    }
    return true;
  }

  bool _validateStep4() {
    if (logoFile.value == null) {
      Get.snackbar(
        "Required",
        "Shop Logo is required",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
    return true;
  }

  // No validation needed for Step 5 (Timing) - default values are set
  void removeGalleryImage(int index) => galleryFiles.removeAt(index);

  void toggleCategory(Map<String, dynamic> cat) {
    final exists = selectedCategories.any(
      (c) => c['categoryId'] == cat['categoryId'],
    );
    if (exists) {
      selectedCategories.removeWhere(
        (c) => c['categoryId'] == cat['categoryId'],
      );
    } else {
      selectedCategories.add(cat);
    }
  }

  Future<void> createShop() async {
    if (isClosed || isLoading.value) return;
    final ownerId = UserGlobal.instance.userId;
    if (!validDocumentId(ownerId)) {
      Get.snackbar('Sign in required', 'Please sign in to create a shop.');
      return;
    }
    // Final validation
    if (!_validateStep1() ||
        !_validateStep2() ||
        !_validateStep3() ||
        !_validateStep4()) {
      return;
    }

    isLoading.value = true;

    try {
      // GENERATE UNIQUE SHOP ID (SHOP + 8 chars with userId merge)
      final shopId = await FirestoreService().generateUniqueShopId(
        UserGlobal.instance.userId,
      );
      // Upload images
      final logoUrl = await StorageService.uploadShopLogo(
        logoFile.value!,
        shopId,
      );
      final galleryUrls = await StorageService.uploadBatch(
        galleryFiles,
        (file) => StorageService.uploadShopGallery(file, shopId),
      );
      final bannerUrls = await StorageService.uploadBatch(
        bannerFiles,
        (file) => StorageService.uploadShopBanner(file, shopId),
      );

      if (isClosed || ownerId != UserGlobal.instance.userId) return;
      final categories = selectedCategories.toList();
      var needsReview = false;
      if (useOther.value) {
        final name = ShopCategoryRequest.clean(otherName.text);
        final existing = allCategories.firstWhereOrNull((item) =>
            ShopCategoryRequest.key(item['categoryName'] ?? '') ==
            ShopCategoryRequest.key(name));
        if (existing == null) {
          categories.add({'categoryId': 'LOCAL_$shopId', 'categoryName': name});
          needsReview = true;
        } else if (!categories.any((item) => item['categoryId'] == existing['categoryId'])) {
          categories.add(existing);
        }
      }
      if (isClosed || ownerId != UserGlobal.instance.userId) return;
      // Create ShopModel instance
      final shop = ShopModel(
        shopId: shopId,
        ownerId: ownerId,
        referredBy: UserGlobal.instance.referredBy,
        referredByUserId: UserGlobal.instance.referredByUserId,
        shopName: shopName.text.trim(),
        shopCategories: categories,
        subCategory: subCategory.text.trim(),
        shopPhone: shopPhone.text.trim(),
        email: shopEmail.text.trim(),
        description: shopDescription.text.trim(),
        shopLogo: logoUrl,
        shopImages: galleryUrls,
        banners: bannerUrls,
        address: {
          'shopNo': shopNo.text.trim(),
          'street': street.text.trim(),
          'area': area.text.trim(),
          'city': city.text.trim(),
          'pincode': pincode.text.trim(),
          'latitude': latitude.value,
          'longitude': longitude.value,
        },

        /// 🔥 FIXED
        categoryUsage: {
          "newInArea": 0,
          "premium": 0,
          "recommended": 0,
          "trending": 0,
        },

        /// 🔥 ADD THIS
        categoryLimits: {
          "newInArea": 0,
          "premium": 0,
          "recommended": 0,
          "trending": 0,
          "Insight": 0,
        },

        weeklyTiming: weeklyTiming,
        // Verification is server/admin-owned. New shops start unverified.
        shopVerified: false,
        isOpen: true,
        isDeleted: false,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      );

      // SAVE USING FIRESTORE SERVICE
      await FirestoreService().createShop(shop, categoryReviewPending: needsReview);

      // Update user with shopId
      await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .update({'shopId': shopId});

      if (ownerId != UserGlobal.instance.userId) return;
      UserGlobal.instance.updateShopId(shopId);

      // Start the one-time activation guide for a newly created shop.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('shop_activation_guide_$shopId', true);

      if (isClosed || ownerId != UserGlobal.instance.userId) return;
      Get.offAllNamed(AppRoutes.shopDashboard);
      Get.snackbar(
        "Success",
        "Shop created! Your Shop ID: $shopId",
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to create shop: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void nextStep() {
    // VALIDATE CURRENT STEP BEFORE GOING NEXT
    bool isValid = false;

    switch (currentStep.value) {
      case 0:
        isValid = _validateStep1();
        break;
      case 1:
        isValid = _validateStep2();
        break;
      case 2:
        isValid = _validateStep3();
        break;
      case 3:
        isValid = _validateStep4();
        break;
      case 4:
        // Final step → create shop
        createShop();
        return;
    }

    if (isValid && currentStep.value < 4) {
      currentStep.value++;
    }
  }

  void previousStep() {
    if (currentStep.value > 0) currentStep.value--;
  }
}
