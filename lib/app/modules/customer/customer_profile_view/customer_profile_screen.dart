import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:shopfinder/app/config/app_branding.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/customer/help_support_screen/help_support_screen.dart';
import 'package:shopfinder/app/modules/customer/rate_and_review_screen/rate_and_review_screen.dart';
import 'package:shopfinder/app/utils/legal_urls.dart';
import 'package:shopfinder/widgets/custom_button.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/services/user_global.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/login_prompt_bottom_sheet.dart';
import 'customer_profile_controller.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CustomerProfileController>();

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Obx(() {
            if (controller.isLoading.value) {
              return _buildShimmerLoading();
            }

            final user = UserGlobal.instance;
            final isLoggedIn = user.isLoggedIn;
            final hasShop = user.shopId != null && user.shopId!.isNotEmpty;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 24),

                  // Profile Header (Clean & Centered)
                  _buildProfileHeader(user, isLoggedIn),

                  const SizedBox(height: 20),

                  // Account Section
                  _buildSectionCard(
                    title: "Account",
                    children: [
                      _buildTile(
                        icon: Icons.storefront_outlined,
                        title: hasShop ? "My Shop" : "Become a Shopkeeper",
                        subtitle:
                            hasShop
                                ? "Manage your store"
                                : "Start selling today",
                        onTap:
                            hasShop
                                ? controller.exploreShop
                                : controller.becomeShopkeeper,
                      ),
                      _buildTile(
                        icon: Icons.person_outline_rounded,
                        title: "View Profile",
                        onTap: controller.viewProfile,
                      ),
                      _buildTile(
                        icon: Icons.lock_outline_rounded,
                        title: "Change Password",
                        onTap: controller.changePassword,
                      ),
                      _buildTile(
                        icon: Icons.receipt_long_outlined,
                        title: "My Orders",
                        subtitle: "Track accepted product requests",
                        onTap: () {
                          Get.toNamed(AppRoutes.customerOrdersScreen);
                        },
                      ),
                      _buildTile(
                        icon: Icons.favorite_border_rounded,
                        title: "My Activity",
                        subtitle: "Wishlist, recent products, saved shops and enquiries",
                        onTap: () {
                          Get.toNamed(AppRoutes.customerEngagementScreen);
                        },
                      ),
                      _buildTile(
                        icon: Icons.share,
                        title: "Referral Services",
                        onTap: () {
                          Get.toNamed(AppRoutes.referralServicesScreen);
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Support & About Section
                  _buildSectionCard(
                    title: "Support & About",
                    children: [
                      _buildTile(
                        icon: Icons.description_outlined,
                        title: "Terms & Conditions",
                       /* onTap:
                            () => _launchUrl(
                              'https://sites.google.com/view/shop-finder/home',
                            ),*/
                        onTap: () => _launchUrl(LegalUrls.terms),
                      ),
                      _buildTile(
                        icon: Icons.privacy_tip_outlined,
                        title: "Privacy Policy",
                        /*onTap:
                            () => _launchUrl(
                              'https://sites.google.com/view/shopfinderprivacypolicy/home',
                            ),*/
                        onTap: () => _launchUrl(LegalUrls.privacyPolicy),
                      ),
                      _buildTile(
                        icon: Icons.card_giftcard_outlined,
                        title: "Referral Rewards Terms",
                        onTap: () => _launchUrl(LegalUrls.referralRewards),
                      ),
                      _buildTile(
                        icon: Icons.person_remove_outlined,
                        title: "Delete Account",
                        subtitle: "Request account and data deletion",
                        onTap: () => _launchUrl(LegalUrls.accountDeletion),
                      ),
                      _buildTile(
                        icon: Icons.settings_outlined,
                        title: "Settings",
                        onTap: controller.openSettings,
                      ),
                      _buildTile(
                        icon: Icons.help_outline_rounded,
                        title: "Help & Support",
                        onTap: () {
                          Get.to(HelpSupportScreen());
                        }, // ← New
                      ),
                      _buildTile(
                        icon: Icons.star_outline_rounded,
                        title: "Rate & Review",
                        onTap: () {
                          Get.to(RateAndReviewScreen());
                        }, // ← New
                      ),
                    ],
                  ),

                  const SizedBox(height: 40),

                  // Logout - Small & Elegant
                  if (isLoggedIn)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: () => controller.logout(),
                          icon: Icon(
                            Icons.logout_rounded,
                            size: 18,
                            color: Colors.black,
                          ),
                          label: Text(
                            "Logout",
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.black,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.grey[300]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Footer
                  Center(
                    child: Column(
                      children: [
                        Text(
                          "Version 1.0.0",
                          style: TextStyle(fontSize: 12, color: Colors.black),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "© 2026 ${AppBranding.name}",
                          style: TextStyle(fontSize: 11, color: Colors.black),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(UserGlobal user, bool isLoggedIn) {
    return Column(
      children: [
        CircleAvatar(
          radius: 45,
          backgroundColor: AppColors.primary.withOpacity(0.7),
          child: CircleAvatar(
            radius: 42,
            backgroundColor: Colors.white,
            child: ClipOval(
              child:
                  isLoggedIn &&
                          user.profileImage != null &&
                          user.profileImage!.isNotEmpty
                      ? CachedNetworkImage(
                        imageUrl: user.profileImage!,
                        fit: BoxFit.cover,
                        width: 84,
                        height: 84,
                        placeholder:
                            (_, __) =>
                                const CircularProgressIndicator(strokeWidth: 2),
                        errorWidget:
                            (_, __, ___) => const Icon(
                              Icons.person,
                              size: 50,
                              color: Colors.grey,
                            ),
                      )
                      : const Icon(Icons.person, size: 50, color: Colors.grey),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isLoggedIn ? (user.fullName ?? "User") : "Guest",
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        if (isLoggedIn) ...[
          Text(
            user.email ?? "email@example.com",
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
          ),
        ] else ...[
          SizedBox(
            width: 150,
            height: 50,

            child: CustomButton(
              prefixIcon: Icon(Icons.login),
              text: "Login",
              onPressed: () {
                LoginPromptBottomSheet.show();
              },
              fontSize: 14,
              backgroundColor: AppColors.black,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
          ),
          Card(
            elevation: 0,
            color: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Colors.black,
        ),
      ),
      subtitle:
          subtitle != null
              ? Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.black87),
              )
              : null,
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.black54),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // Shimmer Loading Effect - Clean & Matching Style
  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[200]!,
      highlightColor: Colors.grey[100]!,
      child: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 24),

            // Profile Photo Placeholder
            CircleAvatar(
              radius: 45,
              backgroundColor: Colors.white,
              child: CircleAvatar(
                radius: 42,
                backgroundColor: Colors.grey[300],
              ),
            ),

            const SizedBox(height: 16),

            // Name Placeholder
            Container(
              width: 180,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),

            const SizedBox(height: 8),

            // Email / Username Placeholder
            Container(
              width: 220,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),

            const SizedBox(height: 32),

            // Account Section Placeholder
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 80,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _shimmerTile(),
                  const SizedBox(height: 8),
                  _shimmerTile(),
                  const SizedBox(height: 8),
                  _shimmerTile(),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Support Section Placeholder
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 120,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _shimmerTile(),
                  const SizedBox(height: 8),
                  _shimmerTile(),
                  const SizedBox(height: 8),
                  _shimmerTile(),
                ],
              ),
            ),

            const SizedBox(height: 48),

            // Logout Placeholder
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Container(
                width: double.infinity,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!),
                ),
              ),
            ),

            const SizedBox(height: 60),

            // Footer Placeholder
            Container(
              width: 120,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerTile() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}
