import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../data/models/user_model.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/product_deep_link_service.dart';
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
  int _referralValidationVersion = 0;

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
    if (!isClosed && picked != null) {
      final formatted = DateFormat('dd/MM/yyyy').format(picked);
      dob.value = formatted;
      dobController.text = formatted;
    }
  }

  // ====================== REFERRAL HANDLING ======================
  Future<void> onReferralCodeChanged(String code) async {
    final normalized = code.trim().toUpperCase();
    final validationVersion = ++_referralValidationVersion;
    ReferralService.manualReferralCode = normalized.isEmpty ? null : normalized;

    // Never use an earlier validation response for a newly edited code.
    isValidReferral.value = false;
    referredByName = null;
    referredByUserId = null;
    if (normalized.length != 8) {
      isCheckingReferral.value = false;
      referralError.value = normalized.isEmpty
          ? ''
          : 'Referral code must be 8 characters';
      return;
    }

    isCheckingReferral.value = true;
    referralError.value = '';
    final referrerInfo = await ReferralService.getReferrerInfo(normalized);
    if (isClosed || validationVersion != _referralValidationVersion ||
        referralController.text.trim().toUpperCase() != normalized) {
      return;
    }

    isCheckingReferral.value = false;
    if (referrerInfo != null &&
        (referrerInfo['userId'] ?? '').isNotEmpty) {
      referredByName = referrerInfo['fullName'];
      referredByUserId = referrerInfo['userId'];
      isValidReferral.value = true;
    } else {
      referralError.value = 'Invalid referral code or verification unavailable';
    }
  }

  void setInitialReferralCode(String code) {
    final normalized = code.trim().toUpperCase();
    // The registration screen may rebuild many times. Validate only once.
    if (referralController.text == normalized) return;
    referralController.text = normalized;
    onReferralCodeChanged(normalized);
  }

  String? get _codeForRegistration {
    // The field is prefilled for a deep link. Do not silently apply a code
    // to an unrelated registration screen that has an empty field.
    final text = referralController.text.trim();
    return text.isEmpty ? null : text.toUpperCase();
  }

  bool _canSubmitReferral(String? code) {
    if (code == null) return true;
    if (isCheckingReferral.value || !isValidReferral.value ||
        referralController.text.trim().toUpperCase() != code) {
      Get.snackbar(
        'Check referral code',
        'Please wait for a valid referral code, or clear the referral field.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
      return false;
    }
    return true;
  }

  /// Show this only after the server saved the actual referring code.
  void _showRegistrationResult(UserModel user, String? submittedCode,
      String welcomeMessage) {
    final applied = submittedCode != null &&
        user.referredBy?.trim().toUpperCase() == submittedCode &&
        (user.referredByUserId ?? '').isNotEmpty;
    Get.snackbar(
      applied ? 'Referral Applied 🎉' : 'Account Created!',
      applied
          ? 'Code: $submittedCode\n$welcomeMessage'
          : (submittedCode == null
          ? welcomeMessage
          : '$welcomeMessage Referral could not be confirmed; please contact support.'),
      backgroundColor: AppColors.success,
      colorText: Colors.white,
      duration: const Duration(seconds: 4),
    );
  }

  void clearReferrerInfo() {
    _referralValidationVersion++;
    referredByName = null;
    referredByUserId = null;
    isValidReferral.value = false;
    isCheckingReferral.value = false;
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

    final referralCode = _codeForRegistration;
    if (!_canSubmitReferral(referralCode)) return;

    isLoading.value = true;

    try {
      final addressData = <String, dynamic>{
        'houseNo': houseNo.text.trim(),
        'street': street.text.trim(),
        'area': area.text.trim(),
        'city': city.text.trim(),
        'pincode': pincode.text.trim(),
      };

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

      await ProductDeepLinkService.clearPendingReferral();
      UserGlobal.instance.setUser(response.user!);
      _showRegistrationResult(
        response.user!, referralCode, 'Welcome, ${fullName.text.trim()}!',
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
    final referralCode = _codeForRegistration;
    if (!_canSubmitReferral(referralCode)) return;
    isGoogleLoading.value = true;

    try {

      final response = await FirebaseAuthService().loginWithGoogle(
        isShopkeeper ? "shopkeeper" : "customer",
        referralCode: referralCode,
        allowRegistration: true,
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

      if (response.message == 'Google account created successfully!') {
        await ProductDeepLinkService.clearPendingReferral();
        _showRegistrationResult(
          user, referralCode, 'Welcome, ${user.fullName}!',
        );
      } else {
        await ProductDeepLinkService.completeReferralLogin();
        Get.snackbar(
          'Welcome back!',
          referralCode == null
              ? 'Welcome, ${user.fullName}!'
              : 'Welcome, ${user.fullName}! Referral codes apply only to newly created accounts.',
          backgroundColor: AppColors.success,
          colorText: Colors.white,
        );
      }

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
