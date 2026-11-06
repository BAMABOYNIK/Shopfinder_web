import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shop_model.dart';

/// A shop gets five free listings. Only a verified, unexpired package with a
/// positive 'All' limit can increase that allowance. Never interpret a missing
/// limit (or 0) as unlimited.
class ShopProductQuota {
  static const int freeProductLimit = 5;

  final int limit;
  final bool hasPaidPlan;

  const ShopProductQuota({required this.limit, required this.hasPaidPlan});

  factory ShopProductQuota.fromShopModel(ShopModel shop) =>
      ShopProductQuota.fromShopData({
        'activePackageId': shop.activePackageId,
        'packageStatus': shop.packageStatus,
        'packageExpiryDate': shop.packageExpiryDate,
        'totalProductLimit': shop.totalProductLimit,
        'categoryLimits': shop.categoryLimits,
      });

  factory ShopProductQuota.fromShopData(Map<String, dynamic> data) {
    final status = data['packageStatus']?.toString().toLowerCase();
    final packageId = data['activePackageId']?.toString().trim() ?? '';
    final expiry = data['packageExpiryDate'];
    final expiryDate = expiry is Timestamp
        ? expiry.toDate()
        : (expiry is DateTime ? expiry : null);

    final rawLimits = data['categoryLimits'];
    final fromCategories = rawLimits is Map ? rawLimits['All'] : null;
    final rawLimit = fromCategories ?? data['totalProductLimit'];
    final planLimit = rawLimit is num
        ? rawLimit.toInt()
        : int.tryParse(rawLimit?.toString() ?? '') ?? 0;

    final paid = status == 'active' &&
        packageId.isNotEmpty &&
        expiryDate != null &&
        expiryDate.isAfter(DateTime.now()) &&
        planLimit > 0;
    return ShopProductQuota(
      limit: paid ? planLimit : freeProductLimit,
      hasPaidPlan: paid,
    );
  }

  static bool isListedProduct(Map<String, dynamic> data) =>
      data['is_deleted'] != true && data['isDeleted'] != true;
}
