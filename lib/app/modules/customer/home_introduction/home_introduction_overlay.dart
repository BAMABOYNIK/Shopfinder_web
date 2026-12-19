/*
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

 */

import 'package:shopfinder/app/config/app_branding.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/services/hive_service.dart';
import '../../../utils/legal_urls.dart';

class HomeIntroductionOverlay {
  static const int policyVersion = 3;

  static const Duration initialDisplayDelay =
  Duration(seconds: 5);

  static String _keyFor(String uid) =>
      'home_intro_v${policyVersion}_$uid';

  static bool shouldShowForCurrentUser() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null || uid.isEmpty) return false;

    final box = Hive.box(HiveService.appBox);

    return box.get(
      _keyFor(uid),
      defaultValue: false,
    ) != true;
  }

  /// Returns true only when the user completes
  /// the automatic first-time introduction.
  ///
  /// Re-opening policies from Settings never
  /// triggers another invitation.
  static Future<bool> show(
      BuildContext context, {
        bool force = false,
      }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null || uid.isEmpty || !context.mounted) {
      return false;
    }

    if (!force && !shouldShowForCurrentUser()) {
      return false;
    }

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
      barrierColor: Colors.black54,
      builder: (_) => const _HomeIntroductionDialog(),
    );

    if (accepted == true &&
        !force &&
        FirebaseAuth.instance.currentUser?.uid == uid) {
      await Hive.box(HiveService.appBox).put(
        _keyFor(uid),
        true,
      );

      return true;
    }

    return false;
  }
}

// ============================================================
// INTRODUCTION DIALOG
// ============================================================

class _HomeIntroductionDialog extends StatefulWidget {
  const _HomeIntroductionDialog();

  @override
  State<_HomeIntroductionDialog> createState() =>
      _HomeIntroductionDialogState();
}

class _HomeIntroductionDialogState
    extends State<_HomeIntroductionDialog> {
  final PageController _controller = PageController();

  int _page = 0;
  bool _accepted = false;
  bool _moving = false;

  Future<void> _open(String url) async {
    try {
      final uri = Uri.parse(url);

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showError();
      }
    } catch (_) {
      if (mounted) {
        _showError();
      }
    }
  }

  void _showError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open this policy page.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _moveTo(int target) async {
    if (_moving) return;

    if (target == 3) {
      if (_accepted) {
        Navigator.of(context).pop(true);
      }

      return;
    }

    _moving = true;

    try {
      if (MediaQuery.of(context).disableAnimations) {
        _controller.jumpToPage(target);
      } else {
        await _controller.animateToPage(
          target,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    } finally {
      _moving = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    // CONSISTENT COLOUR PALETTE
    final colors = theme.colorScheme.copyWith(
      primary: dark
          ? const Color(0xFFADC5D9)
          : const Color(0xFF39566E),

      onPrimary: dark
          ? const Color(0xFF142432)
          : Colors.white,

      surface: dark
          ? const Color(0xFF191C20)
          : Colors.white,

      onSurface: dark
          ? const Color(0xFFF2F4F6)
          : const Color(0xFF20252B),

      onSurfaceVariant: dark
          ? const Color(0xFFBDC4CB)
          : const Color(0xFF515C67),

      outlineVariant: dark
          ? const Color(0xFF393F46)
          : const Color(0xFFE1E5E9),
    );

    final isLastPage = _page == 2;

    return Theme(
      data: theme.copyWith(colorScheme: colors),
      child: Dialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 540,
            maxHeight: 720,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxHeight < 500 ||
                      constraints.maxWidth < 400;

              final horizontalPadding =
              compact ? 16.0 : 24.0;

              final verticalPadding =
              compact ? 10.0 : 18.0;

              return Column(
                children: [
                  // HEADER
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: verticalPadding,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 25,
                          color: colors.primary,
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: Text(
                            AppBranding.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: colors.onSurface,
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        Text(
                          'Step ${_page + 1} of 3',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // PROGRESS INDICATOR
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Row(
                      children: List.generate(3, (index) {
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(
                              milliseconds: 250,
                            ),
                            height: 3,
                            margin: EdgeInsets.only(
                              right: index == 2 ? 0 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: index <= _page
                                  ? colors.primary
                                  : colors.outlineVariant,
                              borderRadius:
                              BorderRadius.circular(4),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  // MAIN CONTENT
                  Expanded(
                    child: PageView(
                      controller: _controller,
                      physics:
                      const NeverScrollableScrollPhysics(),
                      onPageChanged: (value) {
                        setState(() => _page = value);
                      },
                      children: [
                        // PAGE 1
                        _WelcomePage(
                          icon: Icons.travel_explore_outlined,
                          badge: 'EXPLORE NEARBY',
                          title: 'Discover what’s around you',
                          intro:
                          '${AppBranding.name} helps you discover local businesses, products and services near you and further afield.',
                          children: const [
                            _FeatureCard(
                              icon: Icons.search_rounded,
                              title: 'Find what you need',
                              description:
                              'Explore nearby shops, products, offers and services.',
                            ),

                            _FeatureCard(
                              icon: Icons.restaurant_outlined,
                              title: 'Discover local favourites',
                              description:
                              'Browse hotels, motels, restaurants, cafés, local sellers and service providers.',
                            ),

                            _FeatureCard(
                              icon: Icons.access_time_outlined,
                              title: 'Plan your visit',
                              description:
                              'View available business details, opening hours, locations and listings.',
                            ),

                            _FeatureCard(
                              icon: Icons.chat_bubble_outline,
                              title: 'Contact businesses',
                              description:
                              'Connect with businesses through the contact options available on the platform.',
                            ),

                            _InfoBox(
                              icon: Icons.lightbulb_outline,
                              text:
                              'Confirm important details directly with the business before visiting or placing an order.',
                            ),
                          ],
                        ),

                        // PAGE 2
                        _WelcomePage(
                          icon: Icons.storefront_outlined,
                          badge: 'FOR BUSINESS OWNERS',
                          title: 'Let customers find your business',
                          intro:
                          '${AppBranding.name} helps local businesses and independent service providers reach customers nearby and beyond their neighbourhood.',
                          children: [
                            const _FeatureCard(
                              icon: Icons.add_business_outlined,
                              title: 'For everyone',
                              description:
                              'Suitable for shopkeepers, hotels, motels, restaurants, cafés, home businesses, sellers and service providers.',
                            ),

                            const _FeatureCard(
                              icon: Icons.photo_library_outlined,
                              title: 'Showcase your business',
                              description:
                              'Add your products, services, business details, opening hours and supported photos or media.',
                            ),

                            const _FeatureCard(
                              icon: Icons.location_on_outlined,
                              title: 'Get discovered nearby',
                              description:
                              'Help customers find your location and discover what you offer.',
                            ),

                            const _FeatureCard(
                              icon: Icons.business_center_outlined,
                              title: 'Small to Large',
                              description:
                              'Eligible individuals can create a business presence without already being a large company.',
                            ),

                            const _FeatureCard(
                              icon: Icons.handshake_outlined,
                              title: 'Build customer trust',
                              description:
                              'Keep your information accurate and respond responsibly to customer enquiries.',
                            ),

                            _InfoBox(
                              icon: Icons.info_outline_rounded,
                              text:
                              '${AppBranding.name} does not guarantee customers, sales, bookings, reach or profit.',
                            ),
                          ],
                        ),

                        // PAGE 3
                        _PolicyPage(
                          accepted: _accepted,
                          onAcceptedChanged: (value) {
                            setState(() {
                              _accepted = value ?? false;
                            });
                          },
                          onOpen: _open,
                        ),
                      ],
                    ),
                  ),

                  // BOTTOM DIVIDER
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.outlineVariant,
                  ),

                  // BOTTOM NAVIGATION
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: verticalPadding,
                    ),
                    child: Row(
                      children: [
                        if (_page > 0) ...[
                          IconButton.outlined(
                            tooltip: 'Back',
                            onPressed: () =>
                                _moveTo(_page - 1),
                            style: IconButton.styleFrom(
                              foregroundColor:
                              colors.onSurface,
                              minimumSize:
                              const Size(50, 50),
                              side: BorderSide(
                                color: colors.outlineVariant,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(13),
                              ),
                            ),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                            ),
                          ),

                          const SizedBox(width: 12),
                        ],

                        Expanded(
                          child: FilledButton(
                            onPressed:
                            isLastPage && !_accepted
                                ? null
                                : () => _moveTo(_page + 1),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 50),
                              backgroundColor: colors.primary,
                              foregroundColor:
                              colors.onPrimary,
                              disabledBackgroundColor:
                              colors.onSurface
                                  .withOpacity(0.08),
                              disabledForegroundColor:
                              colors.onSurface
                                  .withOpacity(0.4),
                              elevation: 0,
                              padding:
                              const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(13),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    _page == 0
                                        ? 'Continue'
                                        : _page == 1
                                        ? 'Review Policies'
                                        : 'Accept & Continue',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight:
                                      FontWeight.w600,
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 8),

                                Icon(
                                  isLastPage
                                      ? Icons.check_rounded
                                      : Icons.arrow_forward_rounded,
                                  size: 19,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ============================================================
// WELCOME PAGE
// ============================================================

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({
    required this.icon,
    required this.badge,
    required this.title,
    required this.intro,
    required this.children,
  });

  final IconData icon;
  final String badge;
  final String title;
  final String intro;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;
        final padding = compact ? 16.0 : 24.0;

        return SingleChildScrollView(
          key: PageStorageKey<String>(badge),
          primary: false,
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // SECTION ICON
              _SectionIcon(icon: icon),

              const SizedBox(height: 20),

              // CATEGORY
              Text(
                badge,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.3,
                  color: colors.primary,
                ),
              ),

              const SizedBox(height: 8),

              // TITLE
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: compact ? 24 : 27,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.7,
                    color: colors.onSurface,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // DESCRIPTION
              Text(
                intro,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.55,
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 24),

              ...children,
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// SECTION ICON
// ============================================================

class _SectionIcon extends StatelessWidget {
  const _SectionIcon({
    required this.icon,
  });

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: colors.onSurface.withOpacity(0.045),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(
        icon,
        color: colors.primary,
        size: 32,
      ),
    );
  }
}

// ============================================================
// FEATURE CARD
// ============================================================

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colors.onSurface.withOpacity(0.045),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 22,
              color: colors.onSurfaceVariant,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// POLICY PAGE
// ============================================================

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
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;
        final padding = compact ? 16.0 : 24.0;

        return SingleChildScrollView(
          key: const PageStorageKey<String>('policies'),
          primary: false,
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionIcon(
                icon: Icons.shield_outlined,
              ),

              const SizedBox(height: 20),

              Text(
                'PRIVACY & TERMS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.3,
                  color: colors.primary,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Your privacy & safety',
                style: TextStyle(
                  fontSize: compact ? 24 : 27,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.7,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'Please review the policies that apply to using '
                    '${AppBranding.name}. Business users should also '
                    'review seller-specific rules.',
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.55,
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 22),

              // POLICY LINKS
              Material(
                color: colors.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: colors.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _PolicyLink(
                      icon: Icons.description_outlined,
                      label: 'Terms & Conditions',
                      url: LegalUrls.terms,
                      onOpen: onOpen,
                    ),

                    _PolicyLink(
                      icon: Icons.lock_outline_rounded,
                      label: 'Privacy Policy',
                      url: LegalUrls.privacyPolicy,
                      onOpen: onOpen,
                    ),

                    _PolicyLink(
                      icon: Icons.storefront_outlined,
                      label: 'Seller / Business Terms',
                      url: LegalUrls.sellerTerms,
                      onOpen: onOpen,
                    ),

                    _PolicyLink(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Payments & Refunds',
                      url: LegalUrls.paymentsAndRefunds,
                      onOpen: onOpen,
                    ),

                    _PolicyLink(
                      icon: Icons.card_giftcard_outlined,
                      label: 'Referral & Rewards Policy',
                      url: LegalUrls.referralRewards,
                      onOpen: onOpen,
                    ),

                    _PolicyLink(
                      icon: Icons.delete_outline_rounded,
                      label: 'Account & Data Deletion',
                      url: LegalUrls.accountDeletion,
                      onOpen: onOpen,
                    ),

                    _PolicyLink(
                      icon: Icons.support_agent_outlined,
                      label: 'Contact & Grievance',
                      url: LegalUrls.contactAndGrievance,
                      onOpen: onOpen,
                      showDivider: false,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // PLATFORM RULES
              Text(
                'Important platform rules',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 16),

              const _RuleItem(
                text: 'Provide accurate information.',
              ),

              const _RuleItem(
                text: 'Use the app lawfully.',
              ),

              const _RuleItem(
                text:
                'Do not post prohibited, misleading or unsafe listings or content.',
              ),

              const _RuleItem(
                text: 'Respect other users and businesses.',
              ),

              const _RuleItem(
                text:
                'Follow any category, payment, seller or safety requirements that apply.',
              ),

              const SizedBox(height: 10),

              const _InfoBox(
                icon: Icons.info_outline_rounded,
                text:
                'Accounts or content may be restricted or '
                    'removed when necessary to enforce platform '
                    'rules or legal obligations. Policies may be '
                    'updated, and the published policy pages are '
                    'the current source of terms.',
              ),

              const SizedBox(height: 22),

              // ACCEPTANCE CHECKBOX
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: accepted
                      ? colors.primary.withOpacity(0.05)
                      : colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: accepted
                        ? colors.primary
                        : colors.outlineVariant,
                    width: 1.2,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: CheckboxListTile(
                    value: accepted,
                    onChanged: onAcceptedChanged,
                    activeColor: colors.primary,
                    checkColor: colors.onPrimary,
                    controlAffinity:
                    ListTileControlAffinity.leading,
                    contentPadding:
                    const EdgeInsets.fromLTRB(
                      4,
                      8,
                      14,
                      8,
                    ),
                    checkboxShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: Text(
                      'I agree to the Terms & Conditions and '
                          'applicable platform/business policies, '
                          'and I acknowledge the Privacy Policy.',
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),

              if (accepted) ...[
                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: colors.primary,
                      size: 18,
                    ),

                    const SizedBox(width: 6),

                    Flexible(
                      child: Text(
                        'You’re ready to continue!',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// POLICY LINK
// ============================================================

class _PolicyLink extends StatelessWidget {
  const _PolicyLink({
    required this.icon,
    required this.label,
    required this.url,
    required this.onOpen,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final String url;
  final Future<void> Function(String) onOpen;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        InkWell(
          onTap: () => onOpen(url),
          mouseCursor: SystemMouseCursors.click,
          hoverColor: colors.onSurface.withOpacity(0.04),
          splashColor: colors.primary.withOpacity(0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: colors.onSurfaceVariant,
                  size: 21,
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                Icon(
                  Icons.open_in_new_rounded,
                  size: 16,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),

        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            indent: 51,
            color: colors.outlineVariant,
          ),
      ],
    );
  }
}

// ============================================================
// RULE ITEM
// ============================================================

class _RuleItem extends StatelessWidget {
  const _RuleItem({
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_rounded,
              color: colors.onSurfaceVariant,
              size: 18,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// INFORMATION BOX
// ============================================================

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.onSurface.withOpacity(0.035),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: colors.onSurfaceVariant,
            size: 20,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}