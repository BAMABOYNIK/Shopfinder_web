import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../modules/refferel_system/referrel_service.dart';
import 'hive_service.dart';
import 'shopfinder_link_service.dart';

/// Compatibility facade for the latest app's product/referral dispatcher.
/// The web-compatible ShopFinderLinkService remains the sole link listener.
class ProductDeepLinkService {
  static void finishDashboardChecks({bool openedProduct = false}) =>
      ShopFinderLinkService.finishDashboardChecks(openedProduct: openedProduct);
  static void handleRestoredSignedInReferral(String code) =>
      ShopFinderLinkService.handleRestoredSignedInReferral(code);
  static Future<void> initialize() => ShopFinderLinkService.initialize();
  static String? productIdFromUri(Uri uri) =>
      ShopFinderLinkService.productIdFromUri(uri);
  static void setDashboardReady(bool ready) =>
      ShopFinderLinkService.setDashboardReady(ready);
  static Future<bool> openPendingProduct() =>
      ShopFinderLinkService.openPendingProduct();

  /// Only a scanned/opened link can trigger a follow on an existing account.
  static Future<void> completeReferralLogin() async {
    final code = ReferralService.referralFromLink;
    try {
      await clearPendingReferral();
      // Referral installs bypass onboarding on first launch.
      if (code != null) await HiveService.setOnboardingShown();
    } catch (error) {
      debugPrint('Could not save referral login state: $error');
    }
    if (code == null) return;

    try {
      await FirebaseFunctions.instance
          .httpsCallable('followReferralShop')
          .call({'code': code})
          .timeout(const Duration(seconds: 10));
    } catch (error) {
      debugPrint('Referral shop follow could not be confirmed: $error');
      Get.snackbar(
        'Signed in',
        'Could not confirm the shop follow. Check your followed shops.',
      );
    }
  }

  static Future<void> clearPendingReferral() =>
      ShopFinderLinkService.clearPendingReferral();
}
