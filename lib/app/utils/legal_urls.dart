import 'package:shopfinder/app/config/app_branding.dart';

/// Public app legal, support, and account-management URLs.
///
/// Keep these values centralized so every customer and shopkeeper screen opens
/// the same production policy pages.
abstract final class LegalUrls {
  static const String base = AppBranding.legalBaseUrl;

  static const String privacyPolicy = '$base/privacy-policy';
  static const String terms = '$base/terms';
  static const String sellerTerms = '$base/seller-terms';
  static const String paymentsAndRefunds = '$base/payments-refunds';
  static const String referralRewards = '$base/referral-rewards';
  static const String accountDeletion = '$base/account-deletion';
  static const String contactAndGrievance = '$base/contact-grievance';

  static const String supportEmail = 'shopfindersupport@gmail.com';
  static const String grievanceEmail = 'bhasmenikhil1996@gmail.com';
  static const String grievancePhone = '+917262880801';
}
