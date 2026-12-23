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
  final String shopId =
      UserGlobal.instance.shopId!; // Assumes shopId is set in UserGlobal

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
    isLoading.value = true;
    try {
      final shopDoc =
          await FirebaseFirestore.instance
              .collection('shops')
              .doc(shopId)
              .get();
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
    isLoading.value = true;
    try {
      await FirebaseFirestore.instance.collection('shops').doc(shopId).update({
        'weeklyTiming': weeklyTiming,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      ShopGlobal.instance.updateWeeklyTiming(weeklyTiming);
      ShopGlobal.instance.refreshCurrentShop();
      Get.snackbar(
        "Success",
        "Shop timings updated successfully",
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );
    } catch (e) {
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
