import 'package:shopfinder/app/config/app_branding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class ReferralService {
  static String? referralFromLink;
  static String? manualReferralCode;

  static final FirebaseFunctions _functions = FirebaseFunctions.instance;
  static bool shouldNavigateToRegister = false;

  static const String usersCollection = 'users';

  // Called only by ShopFinderLinkService. Do not show "Applied" before the
  // server has created a profile with this referral code.
  static void showAlreadyLoggedInMessage() {
    Get.snackbar('Already logged in',
      'You are already logged in. Referral links are for new registrations only.',
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 3));
  }

  static void handleDeepLink(Uri uri) {
    if (uri.path != '/register') return;
    final code = (uri.queryParameters['ref'] ??
        uri.queryParameters['ref_code'] ?? '').trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{8}$').hasMatch(code)) return;
    // Repeated browser link events must not enqueue duplicate registrations.
    if (shouldNavigateToRegister && referralFromLink == code) return;
    referralFromLink = code;
    shouldNavigateToRegister = true;
  }

  /// Validates a referral without allowing the client to query private user
  /// documents. The server returns only the display name and UID needed by UI.
  static Future<Map<String, String>?> getReferrerInfo(String code, {bool reportErrors = false}) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) return null;

    try {
      final result = await _functions.httpsCallable('validateReferralCode').call({
        'code': normalized,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      if (data['valid'] != true) return null;
      return {
        'fullName': (data['fullName'] ?? '${AppBranding.name} user').toString(),
        'userId': (data['userId'] ?? '').toString(),
      };
    } catch (_) {
      if (reportErrors) rethrow;
      return null;
    }
  }

  /// Server-only referral mutation kept for any existing flow that applies a
  /// referral after account creation. New registrations pass the code directly
  /// to createUserProfile so the association is created atomically.
  static Future<void> applyReferral(String referralCode) async {
    if (FirebaseAuth.instance.currentUser == null) {
      throw Exception('User not logged in');
    }

    final code = referralCode.trim().toUpperCase();
    await _functions.httpsCallable('applyReferral').call({'code': code});

    referralFromLink = null;
    manualReferralCode = null;

    Get.snackbar(
      'Success',
      'Referral applied successfully!',
      snackPosition: SnackPosition.TOP,
    );
  }

  static Stream<DocumentSnapshot> getUserReferralStream() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) throw Exception('User not logged in');

    return FirebaseFirestore.instance
        .collection(usersCollection)
        .doc(userId)
        .snapshots();
  }
}
