import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/services/hive_service.dart';
import '../../routes/app_routes.dart';

class OnboardingController extends GetxController {
  final PageController pageController = PageController();
  RxInt currentPage = 0.obs;

  @override
  void onInit() {
    super.onInit();
  }

  void goNext() {
    pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeIn,
    );
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  onFinishOnboarding() async {
    await HiveService.setOnboardingShown();
    Get.offAllNamed(AppRoutes.loginScreen);
  }
}
