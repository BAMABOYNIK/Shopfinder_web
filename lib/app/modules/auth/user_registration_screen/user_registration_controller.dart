import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../data/models/user_model.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/user_global.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';
import '../../refferel_system/referrel_service.dart';

class UserRegistrationController extends GetxController {
  // Form Controllers
  final fullName = TextEditingController();
  final email = TextEditingController();
  final dobController = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  // Address Controllers (commented but kept for future use)
  final houseNo = TextEditingController();
  final street = TextEditingController();
  final area = TextEditingController();
  final city = TextEditingController();
  final pincode = TextEditingController();

  // Reactive variables
  final dob = "".obs;
  final showPassword = false.obs;
  final showConfirmPassword = false.obs;
  final isLoading = false.obs;

  // Referral
  final referralController = TextEditingController();

  // Referral State
  String? referredByName;
  String? referredByUserId;
  final RxString referralError = ''.obs;
  final RxBool isValidReferral = false.obs;
  final RxBool isCheckingReferral = false.obs;

  // Toggle Password Visibility
  void togglePassword() => showPassword.toggle();

  void toggleConfirmPassword() => showConfirmPassword.toggle();

  Future<void> pickDOB(BuildContext context) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder:
          (context, child) => Theme(
            data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(primary: AppColors.primary),
            ),
            child: child!,
          ),
    );
    if (picked != null) {
      final formatted = DateFormat('dd/MM/yyyy').format(picked);
      dob.value = formatted;
      dobController.text = formatted;
    }
  }

  // ====================== REFERRAL HANDLING ======================
  Future<void> onReferralCodeChanged(String code) async {
    ReferralService.manualReferralCode = code;

    if (code.length != 8) {
      referralError.value =
          code.isEmpty ? '' : "Referral code must be 8 characters";
      isValidReferral.value = false;
      referredByName = null;
      referredByUserId = null;
      return;
    }

    isCheckingReferral.value = true;
    referralError.value = '';

    final referrerInfo = await ReferralService.getReferrerInfo(code);

    isCheckingReferral.value = false;

    if (referrerInfo != null) {
      referredByName = referrerInfo["fullName"];
      referredByUserId = referrerInfo["userId"];
      isValidReferral.value = true;
      referralError.value = '';
    } else {
      referredByName = null;
      referredByUserId = null;
      isValidReferral.value = false;
      referralError.value = "Invalid referral code";
    }
  }

  void setInitialReferralCode(String code) {
    referralController.text = code;
    onReferralCodeChanged(code); // Auto validate
  }

  void clearReferrerInfo() {
    referredByName = null;
    referredByUserId = null;
    isValidReferral.value = false;
    referralError.value = '';
  }

  // Beautiful Referral Status Widget
  Widget referralStatusWidget() {
    if (isCheckingReferral.value) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    if (referralError.value.isNotEmpty) {
      return Text(
        referralError.value,
        style: const TextStyle(color: Colors.red, fontSize: 13),
      );
    }

    if (isValidReferral.value && referredByName != null) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green.shade50, Colors.green.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.green.shade300),
        ),
        child: Row(
          children: [
            const Icon(Icons.person_2_rounded, color: Colors.green, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Referred by",
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade800,
                    ),
                  ),
                  Text(
                    referredByName!,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  // ====================== REGISTRATION ======================
  Future<void> registerWithEmailPassword(bool isShopkeeper) async {
    if (!validateForm()) return;

    if (referralController.text.trim().isNotEmpty && !isValidReferral.value) {
      Get.snackbar(
        'Invalid referral',
        'Please use a valid referral code or clear the referral field.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;

    try {
      final addressData = <String, dynamic>{
        'houseNo': houseNo.text.trim(),
        'street': street.text.trim(),
        'area': area.text.trim(),
        'city': city.text.trim(),
        'pincode': pincode.text.trim(),
      };

      final referralCode = referralController.text.trim().isNotEmpty
          ? referralController.text.trim().toUpperCase()
          : ReferralService.referralFromLink?.trim().toUpperCase();

      final response = await FirebaseAuthService().registerUser(
        email: email.text.trim(),
        password: password.text,
        fullName: fullName.text.trim(),
        phone: phone.text.trim().isEmpty ? '' : '+91${phone.text.trim()}',
        role: isShopkeeper ? 'shopkeeper' : 'customer',
        dob: dob.value,
        address: addressData,
        referralCode: referralCode,
      );

      if (!response.success || response.user == null) {
        Get.snackbar(
          'Registration Failed',
          response.message,
          backgroundColor: AppColors.error,
          colorText: Colors.white,
        );
        return;
      }

      ReferralService.referralFromLink = null;
      ReferralService.manualReferralCode = null;
      UserGlobal.instance.setUser(response.user!);

      Get.snackbar(
        'Account Created!',
        'Welcome, ${fullName.text.trim()}!',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
      Get.offAllNamed(AppRoutes.userBottomNavBar);
    } catch (e) {
      Get.snackbar(
        'Error',
        e.toString(),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  bool validateForm() {
    if (fullName.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        dob.value.isEmpty ||
        password.text.isEmpty ||
        confirmPassword.text.isEmpty) {
      Get.snackbar(
        "Error",
        "All fields are required",
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return false;
    }

    if (!GetUtils.isEmail(email.text.trim())) {
      Get.snackbar(
        "Error",
        "Invalid email",
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return false;
    }

    if (password.text.length < 6) {
      Get.snackbar(
        "Error",
        "Password must be at least 6 characters",
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return false;
    }

    if (password.text != confirmPassword.text) {
      Get.snackbar(
        "Error",
        "Passwords do not match",
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return false;
    }

    return true;
  }

  @override
  void onClose() {
    fullName.dispose();
    email.dispose();
    dobController.dispose();
    phone.dispose();
    password.dispose();
    confirmPassword.dispose();
    houseNo.dispose();
    street.dispose();
    area.dispose();
    city.dispose();
    pincode.dispose();
    referralController.dispose();
    super.onClose();
  }

  // ====================== GOOGLE SIGN UP ======================

  final isGoogleLoading = false.obs;

  Future<void> signUpWithGoogle(bool isShopkeeper) async {
    isGoogleLoading.value = true;

    try {
      final referralCode = referralController.text.trim().isNotEmpty
          ? referralController.text.trim().toUpperCase()
          : ReferralService.referralFromLink?.trim().toUpperCase();

      final response = await FirebaseAuthService().loginWithGoogle(
        isShopkeeper ? "shopkeeper" : "customer",
        referralCode: referralCode,
      );

      if (!response.success) {
        Get.snackbar(
          "Google Sign-Up Failed",
          response.message,
          backgroundColor: AppColors.error,
          colorText: Colors.white,
        );
        isGoogleLoading.value = false;
        return;
      }

      UserModel user = response.user!;

      // ============ Check if Account is Deleted ============
      if (user.isDeleted == true) {
        Get.snackbar(
          "Account Suspended",
          "Your account has been deactivated. Please contact support for assistance.",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: const Duration(seconds: 6),
        );
        isGoogleLoading.value = false;
        return;
      }

      // ============ Check if Account is Verified ============
      if (user.isVerified == false) {
        Get.snackbar(
          "Account Not Verified",
          "Your account is not verified yet. Please contact support to activate your account.",
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 6),
        );
        isGoogleLoading.value = false;
        return;
      }

      Get.snackbar(
        "Sign Up Successful",
        "Welcome, ${user.fullName}!",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      // Set user globally
      UserGlobal.instance.setUser(user);

      // Navigate
      Get.offAllNamed(AppRoutes.userBottomNavBar);
    } catch (e) {
      Get.snackbar(
        "Error",
        e.toString(),
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      isGoogleLoading.value = false;
    }
  }
}
