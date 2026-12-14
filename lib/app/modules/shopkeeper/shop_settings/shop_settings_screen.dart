import 'package:shopfinder/app/modules/admin/category_requests/category_requests_screen.dart';
// lib/modules/shopkeeper/shop_settings/shop_settings_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/routes/app_routes.dart';
import 'package:shopfinder/app/modules/customer/home_introduction/home_introduction_overlay.dart';
import 'package:shopfinder/app/utils/app_colors.dart';
import 'package:shopfinder/app/utils/legal_urls.dart';
import 'package:url_launcher/url_launcher.dart';

class ShopSettingsScreen extends StatelessWidget {
  const ShopSettingsScreen({super.key});

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      Get.snackbar(
        "Error",
        "Could not open link",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: AppColors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: [
        const CategoryRequestsTile(),
          // Shop Management Section
          _buildSectionTitle("Shop Management"),
          _buildSettingTile(
            icon: Icons.location_on_outlined,
            title: "Shop Location",
            subtitle: "Change your shop address and pin on map",
            onTap: () => Get.toNamed(AppRoutes.shopkeeperLocationScreen),
          ),
          _buildSettingTile(
            icon: Icons.access_time,
            title: "Shop Timings",
            subtitle: "Set opening & closing hours for each day",
            onTap: () => Get.toNamed(AppRoutes.shopkeeperShopTimeScreen),
          ),
          _buildSettingTile(
            icon: Icons.inventory_2_outlined,
            title: "Product Details & Descriptions",
            subtitle: "Edit descriptions and other details for your products",
            onTap: () => Get.toNamed(AppRoutes.productListScreen),
          ),
          // NEW: Gallery Images Tile
          _buildSettingTile(
            icon: Icons.photo_library_outlined,
            title: "Shop Gallery Images",
            subtitle: "Update shop logo and add up to 5 gallery photos",
            onTap: () => Get.toNamed(AppRoutes.shopGallery),
          ),

          const SizedBox(height: 20),

          // Legal Section
          _buildSectionTitle("Legal"),
          _buildSettingTile(
            icon: Icons.info_outline_rounded,
            title: "App Introduction & Policies",
            subtitle: "Read the 3-page introduction and policies again",
            onTap: () => HomeIntroductionOverlay.show(context, force: true),
          ),
          _buildSettingTile(
            icon: Icons.privacy_tip_outlined,
            title: "Privacy Policy",
            onTap: () => _launchURL(LegalUrls.privacyPolicy),
            trailing: const Icon(Icons.open_in_new, size: 18),
          ),
          _buildSettingTile(
            icon: Icons.description_outlined,
            title: "Terms & Conditions",
            onTap: () => _launchURL(LegalUrls.terms),
            trailing: const Icon(Icons.open_in_new, size: 18),
          ),
          _buildSettingTile(
            icon: Icons.storefront_outlined,
            title: "Seller Terms",
            onTap: () => _launchURL(LegalUrls.sellerTerms),
            trailing: const Icon(Icons.open_in_new, size: 18),
          ),
          _buildSettingTile(
            icon: Icons.payments_outlined,
            title: "Payments & Refunds",
            onTap: () => _launchURL(LegalUrls.paymentsAndRefunds),
            trailing: const Icon(Icons.open_in_new, size: 18),
          ),
          _buildSettingTile(
            icon: Icons.person_remove_outlined,
            title: "Delete Account",
            subtitle: "Request account and data deletion",
            onTap: () => _launchURL(LegalUrls.accountDeletion),
            trailing: const Icon(Icons.open_in_new, size: 18),
          ),
          _buildSettingTile(
            icon: Icons.support_agent_outlined,
            title: "Contact & Grievance",
            onTap: () => _launchURL(LegalUrls.contactAndGrievance),
            trailing: const Icon(Icons.open_in_new, size: 18),
          ),

          const SizedBox(height: 20),

          // Support & Feedback Section
          _buildSectionTitle("Support & Feedback"),
          _buildSettingTile(
            icon: Icons.forum_outlined,
            title: "Report Issue / Suggestion",
            subtitle: "Report a problem or suggest an improvement",
            onTap: () => Get.toNamed(AppRoutes.reportFeedbackScreen),
          ),

          const SizedBox(height: 30),

          // App Info
          Center(
            child: Text(
              "Version 1.0.0", // Update as needed
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      subtitle:
          subtitle != null
              ? Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              )
              : null,
      trailing:
          trailing ??
          const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    );
  }
}
