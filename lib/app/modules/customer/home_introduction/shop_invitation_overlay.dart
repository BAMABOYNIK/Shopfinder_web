import 'package:shopfinder/app/config/app_branding.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../../data/services/hive_service.dart';
import '../../../data/services/user_global.dart';

/// Offered only after the automatic first-time introduction is accepted.
/// Each signed-in account sees it at most once, even after app restarts.
class ShopInvitationOverlay {
  /// Brief breathing room on Home after "Accept & Continue".
  static const Duration displayDelay = Duration(seconds: 4);

  static String _seenKeyFor(String uid) => 'shop_invitation_v1_$uid';

  static bool _hasNoShop(String uid) {
    // Use the same hydrated shop ID that Profile uses. Do not show a prompt
    // if user data belongs to a different account or is not ready yet.
    final user = UserGlobal.instance;
    return user.userId == uid &&
        !(user.shopId?.trim().isNotEmpty ?? false);
  }

  static Future<void> showIfEligible(
    BuildContext context, {
    required VoidCallback onInteresting,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty || !context.mounted) return;

    final box = Hive.box(HiveService.appBox);
    final seenKey = _seenKeyFor(uid);
    if (box.get(seenKey, defaultValue: false) == true || !_hasNoShop(uid)) {
      return;
    }

    // Called only when the user has just accepted the introduction policies.
    // Show the invitation four seconds later, not immediately afterward.
    await Future<void>.delayed(displayDelay);

    // A user may log out, create a shop, or leave the page during the wait.
    // Check again to avoid showing the wrong account's invitation.
    if (!context.mounted ||
        FirebaseAuth.instance.currentUser?.uid != uid ||
        !_hasNoShop(uid) ||
        box.get(seenKey, defaultValue: false) == true) {
      return;
    }

    // Persist independently from the introduction, so tapping either option
    // (or restarting the app) cannot cause this pop-up to repeat.
    await box.put(seenKey, true);
    if (!context.mounted || FirebaseAuth.instance.currentUser?.uid != uid) {
      return;
    }

    final interested = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ShopInvitationDialog(),
    );

    // Re-check identity before navigating: the app might have been logged out
    // while the dialog was being displayed.
    if (interested == true &&
        context.mounted &&
        FirebaseAuth.instance.currentUser?.uid == uid) {
      onInteresting();
    }
  }
}

/// Responsive, accessible invitation designed for high-density mobile screens.
/// True = visit Profile; false = dismiss without navigating.
class ShopInvitationDialog extends StatelessWidget {
  const ShopInvitationDialog({super.key});

  static const _blue = Color(0xFF1262ED);
  static const _deepBlue = Color(0xFF0845BB);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      backgroundColor: Colors.white,
      elevation: 14,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                height: 142,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_deepBlue, _blue, Color(0xFF56ABFF)],
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: -58,
                      right: -36,
                      child: _GlowCircle(diameter: 164),
                    ),
                    Positioned(
                      bottom: -78,
                      left: -40,
                      child: _GlowCircle(diameter: 170),
                    ),
                    Container(
                      height: 88,
                      width: 88,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .19),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .38),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 50,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9F2FF),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Text(
                        'SHOW WHAT YOU’VE GOT',
                        style: TextStyle(
                          color: _deepBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    const Text(
                      'Want to open a\nBusiness or Shop?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF14233E),
                        height: 1.18,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Share what you offer and help people discover your '
                      'business on ${AppBranding.name}!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Color(0xFF53627A),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F6FF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.person_outline_rounded,
                              color: _blue, size: 23),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Go to Profile and create your shop to get started!',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1D4E93),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: _blue,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Interesting',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _deepBlue,
                          side: const BorderSide(color: Color(0xFFC8DAF8)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Not now',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: .10),
      ),
    );
  }
}
