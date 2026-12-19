import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppHelpers {
  /// ==================== SUCCESS ====================
  static void showSuccess({
    required String message,
    String title = "Success",
    int durationSeconds = 4,
  }) {
    _showSnackBar(
      title: title,
      message: message,
      backgroundColor: Colors.green.shade700,
      durationSeconds: durationSeconds,
    );
  }

  /// ==================== ERROR ====================
  static void showError({
    required String message,
    String title = "Error",
    int durationSeconds = 4,
  }) {
    _showSnackBar(
      title: title,
      message: message,
      backgroundColor: Colors.red.shade700,
      durationSeconds: durationSeconds,
    );
  }

  /// ==================== WARNING ====================
  static void showWarning({
    required String message,
    String title = "Warning",
    int durationSeconds = 4,
  }) {
    _showSnackBar(
      title: title,
      message: message,
      backgroundColor: Colors.orange.shade700,
      durationSeconds: durationSeconds,
    );
  }

  /// ==================== PRIVATE METHOD ====================
  static void _showSnackBar({
    required String title,
    required String message,
    required Color backgroundColor,
    int durationSeconds = 4,
  }) {
    try {
      final context = Get.context;
      if (context == null) {
        debugPrint("❌ Get.context is null");
        return;
      }

      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: const TextStyle(fontSize: 14, color: Colors.white),
              ),
            ],
          ),
          backgroundColor: backgroundColor,
          duration: Duration(seconds: durationSeconds),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
        ),
      );
    } catch (e) {
      debugPrint("Snackbar Error: $e");
    }
  }
}
