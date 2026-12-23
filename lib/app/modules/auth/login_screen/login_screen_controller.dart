import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../refferel_system/referrel_service.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/hive_service.dart';
import '../../../data/services/product_deep_link_service.dart';
import '../../../data/services/user_global.dart';

class LoginScreenController extends GetxController {
  final customerFormKey = GlobalKey<FormState>();
  final isLoading = false.obs;

  final customerEmail = TextEditingController();
  final customerPassword = TextEditingController();
  final customerPassVisible = true.obs;
  final customerRemember = false.obs;

  final authService = FirebaseAuthService();

  String? validateEmail(value) {
    if (value == null || value.isEmpty) return 'Email required';
    if (!value.contains('@')) return 'Enter valid email';
    return null;
  }

  String? validatePassword(value) {
    if (value == null || value.isEmpty) return 'Password required';
    if (value.length < 6) return 'Minimum 6 characters';
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    _loadSavedEmail();
  }

  void _loadSavedEmail() {
    final savedEmail = HiveService.getLoginEmail();
    if (savedEmail == null) return;
    customerEmail.text = savedEmail;
    customerRemember.value = true;
  }

  Future<void> login() async {
    if (isClosed || isLoading.value) return;
    final isValid = customerFormKey.currentState?.validate() ?? false;
    if (!isValid) return;

    isLoading.value = true;
    final email = customerEmail.text.trim();
    final password = customerPassword.text;

    try {
      final user = await authService.login(email, password);
      if (isClosed) return;
      if (user == null) {
        Get.snackbar('Login Failed', 'User profile not found.');
        return;
      }

      if (user.isDeleted == true) {
        await authService.logout();
        if (isClosed) return;
        Get.snackbar(
          'Account Suspended',
          'Your account has been deactivated. Please contact support for assistance.',
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: const Duration(seconds: 6),
        );
        return;
      }

      if (user.isVerified == false) {
        await authService.logout();
        if (isClosed) return;
        Get.snackbar(
          'Account Not Verified',
          'Your account is not verified yet. Please contact support to activate your account.',
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 6),
        );
        return;
      }

      if (customerRemember.value) {
        await HiveService.saveLoginEmail(email);
      } else {
        await HiveService.clearLoginEmail();
      }

      // A referral clicked before login must not reappear on the next launch.
      await ProductDeepLinkService.completeReferralLogin();
      if (isClosed) return;
      UserGlobal.instance.setUser(user);
      Get.offAllNamed(AppRoutes.userBottomNavBar);
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        'Login Error',
        e.toString().replaceFirst('Exception: ', ''),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  Future<void> googleLogin(bool isShopkeeper) async {
    if (isClosed || isLoading.value) return;
    isLoading.value = true;
    try {
      await _googleLogin(isShopkeeper);
    } catch (_) {
      if (!isClosed) Get.snackbar('Sign in failed', 'Please try again.');
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  Future<void> _googleLogin(bool isShopkeeper) async {
    final response = await authService.loginWithGoogle(
      isShopkeeper ? 'shopkeeper' : 'customer',
    );

    if (isClosed) return;
    if (!response.success || response.user == null) {
      Get.snackbar(
        'Google Login Failed',
        response.message,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    final UserModel user = response.user!;
    if (user.isDeleted == true || user.isVerified == false) {
      await authService.logout();
      if (isClosed) return;
      Get.snackbar(
        'Account unavailable',
        user.isDeleted == true
            ? 'Your account has been deactivated. Please contact support.'
            : 'Your account is not verified yet. Please contact support.',
      );
      return;
    }

    await ProductDeepLinkService.completeReferralLogin();
    if (isClosed) return;
    UserGlobal.instance.setUser(user);
    Get.offAllNamed(AppRoutes.userBottomNavBar);
  }

  void goToRegister(bool isShopkeeper) {
    if (isClosed || isLoading.value) return;
    Get.toNamed(
      AppRoutes.registerUser,
      arguments: {
        'isShopkeeper': isShopkeeper,
        'ref_code': ReferralService.referralFromLink,
      },
    );
  }

  @override
  void onClose() {
    customerEmail.dispose();
    customerPassword.dispose();
    super.onClose();
  }
}
