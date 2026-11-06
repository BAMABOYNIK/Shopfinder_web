import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/services/firebase_auth_service.dart';
import 'package:shopfinder/app/data/services/global_categories_service.dart';
import 'package:shopfinder/app/data/services/hive_service.dart';
import 'package:shopfinder/app/data/services/product_deep_link_service.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../refferel_system/referrel_service.dart';

class SplashController extends GetxController {
  final authService = FirebaseAuthService();
  final categoriesService = Get.find<GlobalCategoriesService>();

  @override
  void onInit() {
    super.onInit();
    _initializeAppFlow();
  }

  Future<void> _initializeAppFlow() async {
    try {
      // Nice splash delay
      await Future.delayed(const Duration(milliseconds: 2200));

      // Firebase Auth must restore any existing session BEFORE a referral
      // link is allowed to open registration (including cold app launches).
      final signedInUser = await FirebaseAuth.instance.authStateChanges().first;
      final referralCode = ReferralService.shouldNavigateToRegister
          ? ReferralService.referralFromLink
          : null;

      if (referralCode != null) {
        if (signedInUser == null) {
          // Keep the code for the registration controller until sign-up
          // finishes, but consume the navigation flag to avoid redirects.
          ReferralService.shouldNavigateToRegister = false;
          Get.offAllNamed(
            AppRoutes.registerUser,
            arguments: {'ref_code': referralCode, 'isShopkeeper': false},
          );
          return;
        }

        // A signed-in account cannot register again using a referral link.
        // Also discard the persisted link so it cannot cause a later redirect.
        await ProductDeepLinkService.clearPendingReferral();
      }

      // Preserve the existing onboarding behavior for normal launches.
      if (!HiveService.isOnboardingShown() && referralCode == null) {
        Get.offAllNamed(AppRoutes.onboardingScreen);
        return;
      }

      // Load categories early
      await categoriesService.initialize();

      // ────────────────────────────────────────────────
      // PRIORITY 1: Check Firebase current user (works for Google, email, etc.)
      // ────────────────────────────────────────────────
      final currentFirebaseUser = signedInUser;

      if (currentFirebaseUser != null) {
        // Fetch full UserModel from Firestore
        final firestoreUser = await authService.getUserById(
          currentFirebaseUser.uid,
        );

        if (firestoreUser != null) {
          // Account status checks (same as your login flow)
          if (firestoreUser.isDeleted == true) {
            Get.snackbar(
              "Account Suspended",
              "Your account has been deactivated. Please contact support.",
            );
            await authService.logout(); // or signOut()
            Get.offAllNamed(AppRoutes.loginScreen);
            return;
          }
          if (firestoreUser.isVerified == false) {
            Get.snackbar(
              "Account Not Verified",
              "Your account is not verified yet. Please contact support.",
            );
            await authService.logout();
            Get.offAllNamed(AppRoutes.loginScreen);
            return;
          }

          // All good → set global & navigate
          UserGlobal.instance.setUser(firestoreUser);
          _navigateBasedOnRole();
          if (referralCode != null) {
            // Wait for the destination screen before showing the message.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Get.context != null) {
                ReferralService.showAlreadyLoggedInMessage();
              }
            });
          }
          return;
        } else {
          // Rare: Firebase user exists but no Firestore doc → treat as not logged in
          await authService.logout();
        }
      }

      // Firebase Auth persists the signed-in session across app restarts.
      // No plaintext password fallback is needed or stored locally.
      Get.offAllNamed(AppRoutes.loginScreen);
    } catch (e) {
      debugPrint('Splash flow error: $e');
      Get.offAllNamed(AppRoutes.loginScreen);
    }
  }

  /// Navigate to correct dashboard based on logged-in user's role
  void _navigateBasedOnRole() {
    final user = UserGlobal.instance;
    if (user == null) {
      Get.offAllNamed(AppRoutes.loginScreen);
      return;
    }

    if (user.role == "shopkeeper") {
      Get.offAllNamed(AppRoutes.userBottomNavBar);
    } else if (user.role == "customer" || user.role == "both") {
      Get.offAllNamed(AppRoutes.userBottomNavBar);
    } else {
      Get.offAllNamed(AppRoutes.loginScreen);
    }
  }
}
