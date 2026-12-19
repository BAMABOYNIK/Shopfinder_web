import 'package:shopfinder/app/config/app_branding.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:lottie/lottie.dart';

import '../../utils/app_colors.dart';
import 'onboarding_controller.dart';

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // MediaQuery values
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.white,

      body: SafeArea(
        child: IntroductionScreen(
          globalBackgroundColor: AppColors.white,

          pages: [
            /// PAGE 1
            PageViewModel(
              titleWidget: const SizedBox.shrink(),

              bodyWidget: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: height * 0.05),
                  // Image.asset(
                  //   "assets/img/logo.png",
                  //   height: height * 0.30, // responsive
                  // ),
                  Lottie.asset(
                    'assets/lottie/My-Store-animated.json',
                    fit: BoxFit.contain,
                    repeat: true,
                  ),
                  const Text(
                    "Welcome to \"${AppBranding.name}\"\n\nFind nearby shops, compare prices instantly, and shop smarter with ${AppBranding.name}.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),

            /// PAGE 2
            PageViewModel(
              titleWidget: const SizedBox.shrink(),
              bodyWidget: Column(
                children: [
                  SizedBox(height: height * 0.05),
                  Lottie.asset(
                    'assets/lottie/Choose place.json',
                    fit: BoxFit.contain,
                    repeat: true,
                  ),

                  const Text(
                    "For Customers —Search any product,\n set your radius,and get the best \nprices around you.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),

            /// PAGE 3
            PageViewModel(
              titleWidget: const SizedBox.shrink(),
              bodyWidget: Column(
                children: [
                  SizedBox(height: height * 0.05),
                  Lottie.asset(
                    'assets/lottie/Shop.json',
                    fit: BoxFit.contain,
                    repeat: true,
                  ),
                  const Text(
                    "For Shopkeepers —Grow your \nbusiness by listing your shop and\n updating prices in real time.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),

            /// PAGE 4 (Last Page)
            PageViewModel(
              titleWidget: const SizedBox.shrink(),
              bodyWidget: Column(
                children: [
                  SizedBox(height: height * 0.05),
                  Lottie.asset(
                    'assets/lottie/location.json',
                    fit: BoxFit.contain,
                    repeat: true,
                  ),
                  const Text(
                    "Smart Radius Search — Find shops around you effortlessly with precise, real-time results.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ==== NEXT / SKIP / DONE ====
          showSkipButton: true,
          skip: const Text("Skip", style: TextStyle(fontSize: 16)),
          next: const Icon(Icons.arrow_forward),
          done: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  blurRadius: 4,
                  color: Colors.black12,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: const Text(
                "Start",
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          onDone: () => controller.onFinishOnboarding(),

          // ==== DOT DESIGN ====
          dotsDecorator: DotsDecorator(
            size: Size(width * 0.02, width * 0.02),
            activeSize: Size(width * 0.06, width * 0.02),
            activeColor: AppColors.primary,
            color: Colors.grey.shade400,
            spacing: EdgeInsets.symmetric(horizontal: width * 0.01),
            activeShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
          ),
        ),
      ),
    );
  }
}
