// lib/app/modules/settings/settings_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SettingsController extends GetxController {
  // Notification - permanently disabled for now
  final RxBool notificationsEnabled = false.obs;
  final bool isNotificationChangeAllowed = false; // control flag

  // Theme - only Light allowed for now
  final Rx<ThemeMode> themeMode = ThemeMode.light.obs;
  final bool isThemeChangeAllowed = false; // control flag

  // Language - only English allowed for now
  final RxString selectedLanguage = 'English'.obs;
  final List<String> availableLanguages = ['English']; // only English visible

  @override
  void onInit() {
    super.onInit();
    // Force defaults (just in case)
    notificationsEnabled.value = false;
    themeMode.value = ThemeMode.light;
    selectedLanguage.value = 'English';

    // You can later load from storage and decide whether to allow changes
  }

  // Notification toggle - will be ignored if not allowed
  void toggleNotifications(bool value) {
    if (!isNotificationChangeAllowed) {
      return; // silently ignore
    }

    notificationsEnabled.value = value;
    Get.snackbar(
      'Notifications',
      value ? 'Notifications turned ON' : 'Notifications turned OFF',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  void changeTheme(ThemeMode mode) {
    if (!isThemeChangeAllowed || mode != ThemeMode.light) {
      return; // only allow light for now
    }

    themeMode.value = mode;
    Get.changeThemeMode(mode);
  }

  void changeLanguage(String lang) {
    if (lang != 'English') {
      return; // silently ignore other languages
    }

    selectedLanguage.value = lang;
    // No snackbar needed since it's the only option
  }

  // Helper - not really needed anymore but kept for future
  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light Theme';
      case ThemeMode.dark:
        return 'Dark Theme';
      case ThemeMode.system:
        return 'System Default';
    }
  }
}
