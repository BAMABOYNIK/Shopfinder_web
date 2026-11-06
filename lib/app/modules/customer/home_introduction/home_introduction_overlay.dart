import 'package:shopfinder/app/config/app_branding.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/services/hive_service.dart';
import '../../../utils/legal_urls.dart';

class HomeIntroductionOverlay {
  static const int policyVersion = 3;
  static const Duration initialDisplayDelay = Duration(seconds: 5);

  static String _keyFor(String uid) => 'home_intro_v${policyVersion}_$uid';

  static bool shouldShowForCurrentUser() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return false;
    final box = Hive.box(HiveService.appBox);
    return box.get(_keyFor(uid), defaultValue: false) != true;
  }

  /// Returns true only when the user completes the automatic first-time intro.
  /// Re-opening the policies from Settings never triggers another invitation.
  static Future<bool> show(BuildContext context, {bool force = false}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty || !context.mounted) return false;
    if (!force && !shouldShowForCurrentUser()) return false;

    if (!force) {
      await Future<void>.delayed(initialDisplayDelay);
      if (!context.mounted ||
          FirebaseAuth.instance.currentUser?.uid != uid ||
          !shouldShowForCurrentUser()) {
        return false;
      }
    }

    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _HomeIntroductionDialog(),
    );

    if (accepted == true && !force &&
        FirebaseAuth.instance.currentUser?.uid == uid) {
      await Hive.box(HiveService.appBox).put(_keyFor(uid), true);
      return true;
    }
    return false;
  }
}

class _HomeIntroductionDialog extends StatefulWidget {
  const _HomeIntroductionDialog();

  @override
  State<_HomeIntroductionDialog> createState() => _HomeIntroductionDialogState();
}

class _HomeIntroductionDialogState extends State<_HomeIntroductionDialog> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _accepted = false;

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this policy page.')),
      );
    }
  }

  void _next() {
    if (_page < 2) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
      return;
    }
    if (_accepted) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 520, maxHeight: size.height * .82),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Welcome to ${AppBranding.name}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text('${_page + 1}/3', style: TextStyle(color: Colors.grey.shade600)),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: PageView(
                  controller: _controller,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (value) => setState(() => _page = value),
                  children: [
                    _SimplePage(
                      icon: Icons.search_rounded,
                      title: '',
                      intro: '${AppBranding.name} helps you discover useful businesses, products and services around you.Explore every shop and services from near to extent.',
                      bullets: const [
                        'Find nearby shops, products, offers and services.',
                        'View available business details such as location, timings and listings.',
                        'Explore hotels, motels, restaurants, local sellers and service providers as they join the platform.',
                        'Contact or interact with businesses through features available in the app.',
                        'Use listing information as a starting point and confirm important details directly with the business when needed.',
                      ],
                    ),
                    _SimplePage(
                      icon: Icons.storefront_outlined,
                      title: 'For businesses & providers',
                      intro: '${AppBranding.name} is designed for local businesses and people who want to build a visible local to upper presence.and reach to to every corner in need.',
                      bullets: const [
                        'Suitable for shopkeepers, hotels, motels, restaurants, cafés, home businesses, sellers and service providers.',
                        'Create and maintain a business presence with relevant details, listings, location, timings and media supported by the app.',
                        'Improve discoverability by helping nearby users find what you offer.',
                        'Start small: eligible individuals can set up a business presence without needing to already be a large company.',
                        'Keep information accurate and respond responsibly to users. ${AppBranding.name} does not guarantee customers, sales, bookings, reach or profit.',
                      ],
                    ),
                    _PolicyPage(
                      accepted: _accepted,
                      onAcceptedChanged: (value) => setState(() => _accepted = value ?? false),
                      onOpen: _open,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (_page > 0)
                    TextButton(
                      onPressed: () => _controller.previousPage(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      ),
                      child: const Text('Back'),
                    )
                  else
                    const SizedBox(width: 72),
                  const Spacer(),
                  FilledButton(
                    onPressed: _page == 2 && !_accepted ? null : _next,
                    child: Text(_page == 2 ? 'Accept & Continue' : 'Next'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SimplePage extends StatelessWidget {
  const _SimplePage({
    required this.icon,
    required this.title,
    required this.intro,
    required this.bullets,
  });

  final IconData icon;
  final String title;
  final String intro;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(intro, style: const TextStyle(fontSize: 14, height: 1.4)),
          const SizedBox(height: 12),
          ...bullets.map((text) => _Bullet(text)),
        ],
      ),
    );
  }
}

class _PolicyPage extends StatelessWidget {
  const _PolicyPage({
    required this.accepted,
    required this.onAcceptedChanged,
    required this.onOpen,
  });

  final bool accepted;
  final ValueChanged<bool?> onAcceptedChanged;
  final Future<void> Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.policy_outlined, size: 32),
          const SizedBox(height: 10),
          const Text('Privacy, terms & important policies', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Please review the policies that apply to using ${AppBranding.name}. Business users should also review seller-specific rules.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 10),
          _PolicyLink('Terms & Conditions', LegalUrls.terms, onOpen),
          _PolicyLink('Privacy Policy', LegalUrls.privacyPolicy, onOpen),
          _PolicyLink('Seller / Business Terms', LegalUrls.sellerTerms, onOpen),
          _PolicyLink('Payments & Refunds', LegalUrls.paymentsAndRefunds, onOpen),
          _PolicyLink('Referral & Rewards Policy', LegalUrls.referralRewards, onOpen),
          _PolicyLink('Account & Data Deletion', LegalUrls.accountDeletion, onOpen),
          _PolicyLink('Contact & Grievance', LegalUrls.contactAndGrievance, onOpen),
          const SizedBox(height: 8),
          const Text(
            'Important platform rules: provide accurate information; use the app lawfully; do not post prohibited, misleading or unsafe listings/content; respect other users and businesses; and follow any category, payment, seller or safety requirements that apply. Accounts or content may be restricted or removed when necessary to enforce platform rules or legal obligations. Policies may be updated, and the published policy pages are the current source of terms.',
            style: TextStyle(fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: accepted,
            onChanged: onAcceptedChanged,
            title: const Text(
              'I agree to the Terms & Conditions and applicable platform/business policies, and I acknowledge the Privacy Policy.',
              style: TextStyle(fontSize: 13, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyLink extends StatelessWidget {
  const _PolicyLink(this.label, this.url, this.onOpen);

  final String label;
  final String url;
  final Future<void> Function(String) onOpen;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onOpen(url),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
            const Icon(Icons.open_in_new, size: 17),
          ],
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 7),
            child: Icon(Icons.circle, size: 6),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4))),
        ],
      ),
    );
  }
}
