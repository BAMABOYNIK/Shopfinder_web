import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/shop_gallery/shop_gallery_controller.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';

class ShopGalleryController extends GetxController {
  final isLoading = false.obs;
  final ImagePicker picker = ImagePicker();

  // Logo
  final logoFile = Rxn<XFile>();
  final currentLogoUrl = ''.obs;

  // Gallery
  final galleryFiles = <XFile>[].obs;
  final currentGalleryUrls = <String>[].obs;

  // Combined display list: local + remote
  List<Map<String, dynamic>> get displayGalleryImages {
    List<Map<String, dynamic>> list = [];

    // Add remote images first
    for (var url in currentGalleryUrls) {
      list.add({'path': url, 'isLocal': false});
    }

    // Add new local images
    for (var file in galleryFiles) {
      list.add({'path': file.path, 'isLocal': true});
    }

    return list;
  }

  final String shopId = UserGlobal.instance.shopId ?? '';

  @override
  void onInit() {
    super.onInit();
    loadShopImages();
  }

  Future<void> loadShopImages() async {
    if (isClosed || !validDocumentId(shopId)) return;
    isLoading.value = true;
    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('shops')
              .doc(shopId)
              .get();
      if (isClosed || UserGlobal.instance.shopId != shopId) return;

      if (doc.exists) {
        final data = doc.data()!;
        currentLogoUrl.value = data['shopLogo'] ?? '';
        final List<dynamic> images = data['shopImages'] ?? [];
        currentGalleryUrls.assignAll(images.cast<String>());
      }
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        "Error",
        "Failed to load images: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> pickLogo() async {
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 640,
      maxHeight: 640,
      imageQuality: 84,
    );
    if (picked != null) {
      logoFile.value = picked;
    }
  }

  Future<void> pickGalleryImages() async {
    final picked = await picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 82,
    );
    if (picked.isNotEmpty) {
      final remainingSlots = 5 - displayGalleryImages.length;
      final toAdd = picked.take(remainingSlots).toList();
      galleryFiles.addAll(toAdd);

      if (picked.length > remainingSlots) {
        Get.snackbar(
          "Limit",
          "Only 5 gallery images allowed",
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
      }
    }
  }

  void removeGalleryImage(int index) {
    final allImages = displayGalleryImages;
    if (index < currentGalleryUrls.length) {
      // Removing a remote image
      currentGalleryUrls.removeAt(index);
    } else {
      // Removing a local image
      final localIndex = index - currentGalleryUrls.length;
      galleryFiles.removeAt(localIndex);
    }
  }

  Future<void> updateGallery() async {
    if (isClosed) return;
    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {
      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');
      return;
    }
    if (logoFile.value == null && currentLogoUrl.value.isEmpty) {
      Get.snackbar(
        "Required",
        "Shop logo is required",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;
    try {
      String? newLogoUrl = currentLogoUrl.value;

      // Upload new logo if changed
      if (logoFile.value != null) {
        newLogoUrl = await StorageService.uploadShopLogo(
          logoFile.value!,
          shopId,
        );
      }

      // Upload new gallery images
      final List<String> finalGalleryUrls = List.from(currentGalleryUrls);
      for (var file in galleryFiles) {
        final url = await StorageService.uploadShopGallery(file, shopId);
        finalGalleryUrls.add(url);
      }

      // Update Firestore
      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      await FirebaseFirestore.instance.collection('shops').doc(shopId).update({
        'shopLogo': newLogoUrl,
        'shopImages': finalGalleryUrls.take(5).toList(), // Max 5
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (isClosed || UserGlobal.instance.shopId != shopId) return;

      Get.snackbar(
        "Success",
        "Shop images updated successfully",
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );

      // Refresh loaded data and the shared in-memory shop profile.
      final savedGallery = finalGalleryUrls.take(5).toList();
      currentLogoUrl.value = newLogoUrl!;
      currentGalleryUrls.assignAll(savedGallery);
      ShopGlobal.instance.updateShopLogo(newLogoUrl);
      ShopGlobal.instance.updateShopImages(savedGallery);
      ShopGlobal.instance.refreshCurrentShop();
      galleryFiles.clear();
      logoFile.value = null;
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        "Error",
        "Failed to update images: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
