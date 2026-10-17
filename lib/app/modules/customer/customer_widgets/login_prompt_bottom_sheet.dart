// lib/app/widgets/login_prompt_bottom_sheet.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/routes/app_routes.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

class LoginPromptBottomSheet {
  static void show({
    String? title = "Login Required",
    String? message =
        "Please login to access this feature, save your favorites, get personalized recommendations, and enjoy a seamless shopping experience.",
    String? primaryButtonText = "Login Now",
    String? secondaryButtonText = "Continue as Guest",
    VoidCallback? onLoginSuccess,
    bool barrierDismissible = true,
  }) {
    Get.bottomSheet(
      LoginPromptContent(
        title: title!,
        message: message!,
        primaryButtonText: primaryButtonText!,
        secondaryButtonText: secondaryButtonText!,
        onLoginSuccess: onLoginSuccess,
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.black.withOpacity(0.5),
      enableDrag: barrierDismissible,
      isDismissible: barrierDismissible,
    );
  }
}

class LoginPromptContent extends StatelessWidget {
  final String title;
  final String message;
  final String primaryButtonText;
  final String secondaryButtonText;
  final VoidCallback? onLoginSuccess;

  const LoginPromptContent({
    super.key,
    required this.title,
    required this.message,
    required this.primaryButtonText,
    required this.secondaryButtonText,
    this.onLoginSuccess,
  });

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Icon / Illustration
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 48,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 16),

          // Title
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          // Informative message
          Text(
            message,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 32),

          // Primary Button - Login
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                Get.back(); // close bottom sheet
                Get.toNamed(AppRoutes.loginScreen); // or your login route
                // If you want to come back after login success:
                // You can use Get.toNamed() with then() or use a callback
              },
              icon: const Icon(Icons.login_rounded, size: 20),
              label: Text(
                primaryButtonText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Secondary Button - Guest / Cancel
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () {
                Get.back();
                // Optional: continue as guest logic
              },
              icon: const Icon(Icons.person_outline_rounded, size: 20),
              label: Text(
                secondaryButtonText,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Small note
          Text(
            "It only takes a few seconds • 100% secure",
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
