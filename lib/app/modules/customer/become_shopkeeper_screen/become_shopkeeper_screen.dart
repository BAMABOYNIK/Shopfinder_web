import 'package:shopfinder/app/config/app_branding.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../routes/app_routes.dart';
import '../customer_widgets/login_prompt_bottom_sheet.dart';

class BecomeShopkeeperScreen extends StatelessWidget {
  const BecomeShopkeeperScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Become a Shopkeeper',
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "Join ${AppBranding.name} as a Shopkeeper",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "Reach more customers, manage your inventory easily, and grow your business with our platform.",
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey.shade800,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Why Use Section
              const Text(
                "Why Become a Shopkeeper?",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              _buildInfoCard(
                icon: Icons.trending_up_rounded,
                title: "Grow Your Business",
                description:
                    "Connect with local customers searching for products like yours. Increase visibility and sales effortlessly.",
              ),
              _buildInfoCard(
                icon: Icons.manage_accounts_rounded,
                title: "Easy Management",
                description:
                    "Update products, track orders, and manage stock from one simple dashboard.",
              ),
              _buildInfoCard(
                icon: Icons.security_rounded,
                title: "Secure & Reliable",
                description:
                    "Protected payments, verified reviews, and 24/7 support for peace of mind.",
              ),

              const SizedBox(height: 10),

              // How to Setup Section (Steps)
              const Text(
                "How to Get Started",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
              _buildStep(
                stepNumber: 1,
                title: "Register Your Shop",
                description:
                    "Sign up with your details and verify your account. It's quick and free!",
                lottiePath: 'assets/lottie/Login and Sign up.json',
              ),
              _buildStepArrow(),
              _buildStep(
                stepNumber: 2,
                title: "Set Up Your Profile",
                description:
                    "Add shop name, location, categories, and photos. Make it attractive to draw customers.",
                lottiePath: 'assets/lottie/Isometric data analysis.json',
              ),
              _buildStepArrow(),
              _buildStep(
                stepNumber: 3,
                title: "Add Products",
                description:
                    "List your items with prices, descriptions, and images. Start selling right away.",
                lottiePath:
                    'assets/lottie/Man products marketing Lottie animation.json',
              ),
              _buildStepArrow(),
              _buildStep(
                stepNumber: 4,
                title: "Go Live & Manage",
                description:
                    "Publish your shop, respond to inquiries, and track performance with our tools.",
                lottiePath: 'assets/lottie/Social media react animation.json',
              ),

              const SizedBox(height: 48),

              // Register Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (UserGlobal.instance.isLoggedIn) {
                      Get.offAndToNamed(AppRoutes.shopDashboard);
                    } else {
                      LoginPromptBottomSheet.show(onLoginSuccess: () {});
                    }
                  },
                  icon: const Icon(Icons.storefront_rounded, size: 24),
                  label: const Text(
                    "Register as Shopkeeper",
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28, color: Colors.blue.shade700),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep({
    required int stepNumber,
    required String title,
    required String description,
    required String lottiePath,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Step number circle - compact & elegant
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.blue.shade200, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.shade100.withOpacity(0.4),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    stepNumber.toString(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Content column - more compact
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                        height: 1.2,
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Description - slightly smaller & lighter
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey.shade700,
                        height: 1.35,
                      ),
                    ),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ],
          ),
          // Lottie - smaller & centered
          Center(
            child: SizedBox(
              height: 150,
              child: Lottie.asset(
                lottiePath,
                fit: BoxFit.contain,
                alignment: Alignment.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepArrow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.lightPrimary,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.keyboard_double_arrow_down_outlined,
            size: 30,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
