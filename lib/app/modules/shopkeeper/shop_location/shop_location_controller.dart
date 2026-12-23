import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/shop_location/shop_location_controller.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/shop_global.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';

class ShopLocationController extends GetxController {
  final isLoading = false.obs;

  final shopNo = TextEditingController();
  final street = TextEditingController();
  final area = TextEditingController();
  final city = TextEditingController();
  final pincode = TextEditingController();

  final latitude = 0.0.obs;
  final longitude = 0.0.obs;

  final String shopId = UserGlobal.instance.shopId ?? '';

  @override
  void onInit() {
    super.onInit();
    loadShopLocation();
  }

  Future<void> loadShopLocation() async {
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
        final address = doc.data()?['address'];
        if (address is! Map) return;

        shopNo.text = address['shopNo'] ?? '';
        street.text = address['street'] ?? '';
        area.text = address['area'] ?? '';
        city.text = address['city'] ?? '';
        pincode.text = address['pincode'] ?? '';

        latitude.value = address['latitude']?.toDouble() ?? 0.0;
        longitude.value = address['longitude']?.toDouble() ?? 0.0;
      }
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        "Error",
        "Failed to load location: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateLocation() async {
    if (isClosed) return;
    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {
      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');
      return;
    }
    // Basic validation
    if (shopNo.text.trim().isEmpty ||
        street.text.trim().isEmpty ||
        area.text.trim().isEmpty ||
        city.text.trim().isEmpty ||
        pincode.text.trim().length != 6 ||
        latitude.value == 0.0) {
      Get.snackbar(
        "Invalid",
        "Please fill all fields and select location",
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;
    try {
      final updatedAddress = <String, dynamic>{
        'shopNo': shopNo.text.trim(),
        'street': street.text.trim(),
        'area': area.text.trim(),
        'city': city.text.trim(),
        'pincode': pincode.text.trim(),
        'latitude': latitude.value,
        'longitude': longitude.value,
      };

      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      await FirebaseFirestore.instance.collection('shops').doc(shopId).update({
        'address': updatedAddress,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      ShopGlobal.instance.updateAddress(updatedAddress);
      ShopGlobal.instance.refreshCurrentShop();

      Get.snackbar(
        "Success",
        "Shop location updated successfully",
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        "Error",
        "Failed to update location: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    shopNo.dispose();
    street.dispose();
    area.dispose();
    city.dispose();
    pincode.dispose();
    super.onClose();
  }
}
