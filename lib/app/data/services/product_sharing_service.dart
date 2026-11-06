import 'package:shopfinder/app/config/app_branding.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/product_model.dart';

/// /p/ opens the browser preview first, avoiding the Android App Link
/// handler reserved for older /product/ URLs. The web app is a separate site.
class ProductSharingService {
  static const String domain = AppBranding.appHost;

  static bool isValidProductId(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(value);

  static Uri linkFor(String productId) {
    if (!isValidProductId(productId)) {
      throw ArgumentError.value(productId, 'productId', 'Invalid product ID');
    }
    return Uri.https(domain, '/p/$productId');
  }

  /// On supported mobile browsers this opens the OS's share sheet. Desktop
  /// browsers without Web Share support get a copied link instead.
  static Future<void> shareProduct(
    BuildContext context,
    ProductModel product,
  ) async {
    final Uri link;
    try {
      link = linkFor(product.productId);
    } on ArgumentError {
      _notify(context, 'Unable to share this product.');
      return;
    }
    final name = (product.productName ?? '').trim();
    final title = name.isEmpty ? '${AppBranding.name} product' : name;
    try {
      final renderObject = context.findRenderObject();
      final box = renderObject is RenderBox ? renderObject : null;
      final shareResult = await SharePlus.instance.share(
        ShareParams(
          text: 'Check out $title on ${AppBranding.name}!\n$link',
          subject: title,
          title: 'Share product',
          sharePositionOrigin:
              box == null ? null : box.localToGlobal(Offset.zero) & box.size,
          downloadFallbackEnabled: false,
          mailToFallbackEnabled: false,
        ),
      );
      if (kIsWeb && shareResult.status == ShareResultStatus.unavailable) {
        await copyLink(context, product.productId);
      }
    } catch (_) {
      // Clipboard is supported on Flutter Web, including desktop browsers
      // that lack navigator.share. A user gesture initiates this method.
      await copyLink(context, product.productId);
    }
  }

  static Future<void> copyLink(BuildContext context, String productId) async {
    try {
      await Clipboard.setData(ClipboardData(text: linkFor(productId).toString()));
      _notify(context, 'Product link copied.');
    } catch (_) {
      _notify(context, 'Could not copy the product link.');
    }
  }

  static void _notify(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
