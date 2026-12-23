import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/services/shop_global.dart';
import 'package:shopfinder/app/modules/customer/become_shopkeeper_screen/become_shopkeeper_screen.dart';

import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/hive_service.dart';
import '../../../data/services/user_global.dart';
import '../../../routes/app_routes.dart';
import '../customer_widgets/login_prompt_bottom_sheet.dart';

class CustomerProfileController extends GetxController {
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadProfileData();
  }

  Future<void> loadProfileData() async {
    // isLoading.value = true;
    // await Future.delayed(const Duration(milliseconds: 1)); // Simulate loading
    isLoading.value = false;
  }

  void refreshProfile() => loadProfileData();

  void viewProfile() {
    if (UserGlobal.instance.isLoggedIn) {
      Get.toNamed(AppRoutes.userProfileScreen)?.then((_) {
        // Refresh when coming back
        refreshProfile();
      });
    } else {
      LoginPromptBottomSheet.show(
        onLoginSuccess: () {
          // Optional: retry add to cart after login
        },
      );
    }
  }

  void changePassword() {
    if (UserGlobal.instance.isLoggedIn) {
      Get.toNamed(AppRoutes.customerChangePasswordScreen);
    } else {
      LoginPromptBottomSheet.show(
        onLoginSuccess: () {
          // Optional: retry add to cart after login
        },
      );
    }
  }

  void becomeShopkeeper() {
    if (UserGlobal.instance.shopId == null ||
        UserGlobal.instance.shopId!.isEmpty) {
      Get.to(BecomeShopkeeperScreen());
      // Get.toNamed(AppRoutes.shopRegistration);
    }
  }

  void exploreShop() {
    final shopId = UserGlobal.instance.shopId;
    if (shopId != null && shopId.isNotEmpty) {
      Get.offAndToNamed(AppRoutes.shopDashboard);
    }
  }

  void openSettings() {
    Get.toNamed(AppRoutes.customerSettingsScreen);
  }

  void referralPage() {
    Get.toNamed(AppRoutes.customerSettingsScreen);
  }

  void goToLogin() {
    UserGlobal.instance.clear();
    ShopGlobal.instance.clear();

    Get.toNamed(AppRoutes.loginScreen);
  }

  void logout() {
    Get.defaultDialog(
      title: "Logout",
      middleText: "Are you sure you want to logout?",
      textConfirm: "Yes",
      textCancel: "No",
      confirmTextColor: Colors.white,
      buttonColor: Colors.red.shade600,
      barrierDismissible: false,
      // Prevent closing by tapping outside
      onConfirm: () async {
        await FirebaseAuthService().logout();
        // 1. Clear user/shop data
        UserGlobal.instance.clear();
        ShopGlobal.instance.clear();
        await HiveService.clearCustomer();
        await HiveService.clearShopkeeper();
        // 2. Close dialog safely using GetX (never use Navigator.pop here)
        Get.back();

        // 3. Delay navigation until dialog is fully closed + frame settled
        Future.delayed(const Duration(milliseconds: 100), () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Get.offAllNamed(AppRoutes.loginScreen);
          });
        });
      },
      onCancel: () {
        // Optional: do nothing or show toast
      },
    );
  }
}
