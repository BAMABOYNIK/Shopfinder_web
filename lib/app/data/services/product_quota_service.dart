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

  /// A null result means there is room even if every document is listed.
  /// At the limit, count listed products exactly to honour both delete flags.
  /// The server checks again atomically when it creates the listing.
  Future<int?> usageIfPossiblyFull(String shopId,[Map<String,dynamic>? shop]) async {
    final count=shop?['productUsage'];
    if(count is int&&count>=0&&count<limit&&shop?['productUsageRevision']==(shop?['productQuotaRevision']??0))return null;
    final query = FirebaseFirestore.instance
        .collection('products')
        .where('shopId', isEqualTo: shopId);
    try {
      final total = (await query.limit(limit).count().get()).count;
      if (total != null && total < limit) return null;
    } catch (_) {
      // Older clients can still use the original server query.
    }
    final products = await query.get(const GetOptions(source: Source.server));
    return products.docs.where((doc) => isListedProduct(doc.data())).length;
  }

  static bool isListedProduct(Map<String, dynamic> data) =>
      data['is_deleted'] != true && data['isDeleted'] != true;
}
