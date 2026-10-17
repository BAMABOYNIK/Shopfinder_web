import 'dart:async';

import 'package:get/get.dart';

/// Coordinates customer-shell UI that lives outside an individual tab.
class CustomerChromeController extends GetxController {
  static const Duration bottomNavigationInactivityDuration =
      Duration(seconds: 10);

  final RxBool bottomNavigationVisible = true.obs;

  Timer? _bottomNavigationTimer;
  bool _autoHideEnabled = false;

  bool get autoHideEnabled => _autoHideEnabled;

  /// Enables inactivity hiding for screens that provide a restore button.
  void enableBottomNavigationAutoHide() {
    _autoHideEnabled = true;
    revealBottomNavigation();
  }

  /// Other customer tabs keep their navigation available at all times.
  void disableBottomNavigationAutoHide() {
    _autoHideEnabled = false;
    _bottomNavigationTimer?.cancel();
    bottomNavigationVisible.value = true;
  }

  /// Records interaction without unexpectedly reopening a bar that was hidden.
  void recordActivity() {
    if (!_autoHideEnabled || !bottomNavigationVisible.value) return;
    _scheduleHide();
  }

  /// Called by the product screen's single restore-controls button.
  void revealBottomNavigation() {
    bottomNavigationVisible.value = true;
    if (_autoHideEnabled) _scheduleHide();
  }

  void _scheduleHide() {
    _bottomNavigationTimer?.cancel();
    _bottomNavigationTimer = Timer(
      bottomNavigationInactivityDuration,
      () {
        if (_autoHideEnabled) bottomNavigationVisible.value = false;
      },
    );
  }

  @override
  void onClose() {
    _bottomNavigationTimer?.cancel();
    super.onClose();
  }
}
