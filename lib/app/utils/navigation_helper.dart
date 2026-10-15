import 'package:flutter/material.dart';
import 'package:get/get.dart';

// Navigator.of(Get.overlayContext!, rootNavigator: true).pop();

class NavigationHelper {
  /// Safe Global Back Function (Recommended)
  static void safeBack({bool closeOverlays = true}) {
    try {
      // First close any open snackbars safely
      if (Get.isSnackbarOpen) {
        Get.closeCurrentSnackbar();
      }

      // Then navigate back safely
      if (Get.overlayContext != null) {
        Navigator.of(Get.overlayContext!, rootNavigator: true).pop();
      } else {
        Get.back(closeOverlays: closeOverlays);
      }
    } catch (e) {
      // Fallback
      Get.back(closeOverlays: true);
    }
  }

  /// Alternative: With delay (very useful after showing snackbar)
  static void safeBackWithDelay({int milliseconds = 600}) {
    Future.delayed(Duration(milliseconds: milliseconds), () {
      safeBack();
    });
  }
}
