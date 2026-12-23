import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/shop_timing/shop_timing_controller.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/services/shop_global.dart';

import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';

class ShopTimingController extends GetxController {
  final isLoading = false.obs;
  final weeklyTiming = <String, Map<String, dynamic>>{}.obs;
  final String shopId = UserGlobal.instance.shopId ?? '';

  @override
  void onInit() {
    super.onInit();
    loadTimings();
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

  Future<void> loadTimings() async {
    if (isClosed || !validDocumentId(shopId)) return;
    isLoading.value = true;
    try {
      final shopDoc =
          await FirebaseFirestore.instance
              .collection('shops')
              .doc(shopId)
              .get();
      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      if (shopDoc.exists) {
        final data = shopDoc.data()!;
        if (data.containsKey('weeklyTiming')) {
          weeklyTiming.assignAll(
            Map<String, Map<String, dynamic>>.from(data['weeklyTiming']),
          );
        } else {
          initWeeklyTiming();
        }
      } else {
        initWeeklyTiming();
      }
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        "Error",
        "Failed to load timings: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      initWeeklyTiming();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateTimings() async {
    if (isClosed) return;
    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {
      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');
      return;
    }
    isLoading.value = true;
    try {
      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      await FirebaseFirestore.instance.collection('shops').doc(shopId).update({
        'weeklyTiming': weeklyTiming,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      ShopGlobal.instance.updateWeeklyTiming(weeklyTiming);
      ShopGlobal.instance.refreshCurrentShop();
      Get.snackbar(
        "Success",
        "Shop timings updated successfully",
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        "Error",
        "Failed to update timings: $e",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
