import 'package:shopfinder/app/modules/admin/category_requests/category_requests_screen.dart';
import 'package:shopfinder/app/config/app_branding.dart';
import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:shopfinder/app/utils/legal_urls.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../routes/app_routes.dart';
import '../home_introduction/home_introduction_overlay.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "Help & Support",
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_outlined,
            color: Colors.black87,
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
        const CategoryRequestsTile(),
              // Welcome / Greeting message
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "We're here to help!",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Find answers quickly or contact us if you need personal assistance.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade800,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _buildSectionHeader('About & Policies'),
              const SizedBox(height: 8),
              _buildActionTile(
                icon: Icons.info_outline_rounded,
                title: 'App Introduction & Policies',
                subtitle: 'Read the 3-page introduction and policy information again',
                onTap: () => HomeIntroductionOverlay.show(context, force: true),
              ),

              const SizedBox(height: 32),

              // ── SUPPORT & FEEDBACK SECTION ───────────────────────────────────
              _buildSectionHeader('Support & Feedback'),
              const SizedBox(height: 8),
              _buildActionTile(
                icon: Icons.forum_outlined,
                title: 'Report Issue / Suggestion',
                subtitle: 'Tell us about a problem or share an improvement idea',
                onTap: () => Get.toNamed(AppRoutes.reportFeedbackScreen),
              ),


              const SizedBox(height: 28),

              // Quick Actions Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildQuickActionCard(
                    icon: Icons.report_problem_outlined,
                    label: "Grievance",
                    color: Colors.green.shade600,
                    onTap: () {
                      _launchUrl(LegalUrls.contactAndGrievance);
                    },
                  ),
                  _buildQuickActionCard(
                    icon: Icons.email_outlined,
                    label: "Email Us",
                    color: Colors.blue.shade600,
                    onTap: () {
                      _launchEmail(LegalUrls.supportEmail, "Help Request");
                    },
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // FAQ Section
              const Text(
                "Frequently Asked Questions",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),

              _buildFAQItem(
                question: "How do I find shops near me?",
                answer:
                    "Go to the Map tab or enable location access. We show shops within your selected radius (default: 5 km). You can change it in location settings.",
              ),

              _buildFAQItem(
                question: "Why aren't some products showing up?",
                answer:
                    "Products are filtered by your location, selected categories, and stock status. Try clearing filters or increasing search radius.",
              ),

              _buildFAQItem(
                question: "How can I contact a shop owner?",
                answer:
                    "Tap on any shop card → look for 'Call' or 'Message' buttons. We show verified phone numbers when available.",
              ),

              _buildFAQItem(
                question: "Is my location data safe?",
                answer:
                    "Yes. We only use your location to show nearby shops & products. We never share it with third parties without consent. You can disable it anytime.",
              ),

              _buildFAQItem(
                question: "I found wrong / outdated information",
                answer:
                    "Thank you for helping us improve! Please report it via email or in-app feedback with shop name and screenshot if possible.",
              ),

              const SizedBox(height: 32),

              // Additional Help Options
              const Text(
                "Still need help?",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),

              _buildHelpOption(
                icon: Icons.email_outlined,
                title: "Email Support",
                subtitle: LegalUrls.supportEmail,
                onTap: () => _launchEmail(
                  LegalUrls.supportEmail,
                  "${AppBranding.name} Support Request",
                ),
              ),

              const SizedBox(height: 12),

              _buildHelpOption(
                icon: Icons.description_outlined,
                title: "Terms of Service",
                subtitle: "Our rules and guidelines",
                onTap: () {
                  _launchUrl(LegalUrls.terms);
                },
              ),

              const SizedBox(height: 12),

              _buildHelpOption(
                icon: Icons.privacy_tip_outlined,
                title: "Privacy Policy",
                subtitle: "How we protect your data",
                onTap: () {
                  _launchUrl(LegalUrls.privacyPolicy);
                },
              ),

              const SizedBox(height: 12),

              _buildHelpOption(
                icon: Icons.receipt_long_outlined,
                title: "Payments & Refunds",
                subtitle: "Website package payment information",
                onTap: () => _launchUrl(LegalUrls.paymentsAndRefunds),
              ),

              const SizedBox(height: 12),

              _buildHelpOption(
                icon: Icons.person_remove_outlined,
                title: "Delete Account",
                subtitle: "Request account and data deletion",
                onTap: () => _launchUrl(LegalUrls.accountDeletion),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 32, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQItem({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            answer,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: Colors.blue.shade700, size: 28),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 18,
        color: Colors.grey,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: Colors.white,
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _launchEmail(String email, String subject) async {
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': subject},
    );
    await launchUrl(uri);
  }
}
Widget _buildSectionHeader(String title) {
  return Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Colors.grey[800],
      ),
    ),
  );
}

Widget _buildActionTile({
  required IconData icon,
  required String title,
  required String subtitle,
  required VoidCallback onTap,
}) {
  return Card(
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Colors.grey.shade200),
    ),
    child: ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFFE7F0FF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: const Color(0xFF0573FA),
          size: 22,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 15),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
    ),
  );
}
