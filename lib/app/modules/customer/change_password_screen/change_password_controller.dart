import 'package:shopfinder/app/data/services/shop_global.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/routes/app_routes.dart';


class ChangePasswordController extends GetxController {
  // Form controllers
  final oldPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // Form keys
  final formKey = GlobalKey<FormState>();

  // Observables
  final isLoading = false.obs;
  final obscureOldPassword = true.obs;
  final obscureNewPassword = true.obs;
  final obscureConfirmPassword = true.obs;

  // Validation messages
  String? validateOldPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your current password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? validateNewPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a new password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }

    return null;
  }

  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your new password';
    }
    if (value != newPasswordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> changePassword(BuildContext context) async {
    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) {
      return;
    }

    isLoading.value = true;

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("No user is currently signed in");
      }

      if (user.email == null) {
        Get.snackbar('Unavailable', 'An email account is required.');
        return;
      }
      final oldPassword = oldPasswordController.text.trim();
      final newPassword = newPasswordController.text.trim();

      // 1. Re-authenticate with old password (required by Firebase)
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );

      await user.reauthenticateWithCredential(credential);

      if (isClosed || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      // 2. Update the actual password in Firebase Auth
      await user.updatePassword(newPassword);

      Get.snackbar(
        'Success',
        'Password changed successfully! Please log in again with your new password.',
        backgroundColor: Colors.green.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 5),
      );

      // Clear fields
      if (!isClosed) {
        oldPasswordController.clear();
        newPasswordController.clear();
        confirmPasswordController.clear();
      }

      // Force sign out and go to login (recommended after password change)
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      await FirebaseAuth.instance.signOut();
      ShopGlobal.instance.clear();
      UserGlobal.instance.clear();

      // Navigate to login screen (adjust route name as per your app)
      Get.offAllNamed(
        AppRoutes.loginScreen,
      ); // or AppRoutes.login, LoginScreen(), etc.
    } on FirebaseAuthException catch (e) {
      String errorMsg = 'Failed to change password';

      if (e.code == 'wrong-password') {
        errorMsg = 'Current (old) password is incorrect';
      } else if (e.code == 'weak-password') {
        errorMsg = 'New password is too weak (try 6+ characters with variety)';
      } else if (e.code == 'requires-recent-login') {
        errorMsg =
            'Session expired. Please log in again and try changing password.';
      } else if (e.code == 'user-not-found' || e.code == 'user-disabled') {
        errorMsg = 'Account issue – please contact support';
      } else {
        errorMsg = e.message ?? 'Authentication error';
      }

      Get.snackbar(
        'Error',
        errorMsg,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Something went wrong: ${e.toString()}',
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    oldPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
