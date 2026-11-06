import 'shopfinder_link_service.dart';

/// Compatibility facade for the latest app's product/referral dispatcher.
/// The web-compatible ShopFinderLinkService remains the sole link listener.
class ProductDeepLinkService {
  static Future<void> initialize() => ShopFinderLinkService.initialize();
  static String? productIdFromUri(Uri uri) =>
      ShopFinderLinkService.productIdFromUri(uri);
  static void setDashboardReady(bool ready) =>
      ShopFinderLinkService.setDashboardReady(ready);
  static Future<bool> openPendingProduct() =>
      ShopFinderLinkService.openPendingProduct();
  static Future<void> clearPendingReferral() =>
      ShopFinderLinkService.clearPendingReferral();
}
