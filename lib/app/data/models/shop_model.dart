import 'package:cloud_firestore/cloud_firestore.dart';

class ShopModel {
  final String shopId;
  final String? ownerId;
  final String? referredBy;

  /// newly added
  final String? referredByUserId;

  /// newly added
  final String? shopName;
  final List<dynamic>? shopCategories;
  final String? subCategory;
  final String? shopPhone;
  final String? email;
  final String? description;
  final String? shopLogo;
  final List<String>? shopImages;
  final List<String>? banners; // ← Add this
  final List<String>? insightImages;
  final String? shopCardContentMode;
  final Map<String, dynamic>? address;
  final Map<String, dynamic>? weeklyTiming;
  final bool? shopVerified;
  final bool? isOpen;
  final bool? isDeleted;
  final dynamic createdAt;
  final dynamic updatedAt;

  // Read directly from shops/{shopId}.shopLevel; no package lookup.
  final String? shopLevel;
  final String? activePackageId;
  final String? packageStatus;
  final DateTime? packageExpiryDate;
  // Read-only copy of the backend-owned paid package product limit.
  final int? totalProductLimit;

  /// 🔥 NEW FIELDS
  final Map<String, int> categoryUsage;
  final Map<String, int> categoryLimits;



  ShopModel({
    required this.shopId,
    this.ownerId,
    this.referredBy,
    this.referredByUserId,
    this.shopName,
    this.shopCategories,
    this.subCategory,
    this.shopPhone,
    this.email,
    this.description,
    this.shopLogo,
    this.banners,
    this.insightImages,
    this.shopCardContentMode,
    this.shopImages,
    this.address,
    this.weeklyTiming,
    this.shopVerified,
    this.isOpen,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.shopLevel,
    this.activePackageId,
    this.packageStatus,
    this.packageExpiryDate,
    this.totalProductLimit,

    /// 🔥 NEW
    this.categoryUsage = const {
      "newInArea": 0,
      "premium": 0,
      "recommended": 0,
      "trending": 0,
    },
    this.categoryLimits = const {
      "newInArea": 0,
      "premium": 0,
      "recommended": 0,
      "trending": 0,
      "Insight": 0,
    },
  });

  factory ShopModel.fromMap(Map<String, dynamic> map) => ShopModel(
    shopId: map['shopId'] ?? '',
    ownerId: map['ownerId'],
    referredBy: map['referredBy'],
    referredByUserId: map['referredByUserId'],
    shopName: map['shopName'],
    shopCategories: map['shopCategories'],
    subCategory: map['subCategory'],
    shopPhone: map['shopPhone'],
    email: map['email'],
    description: map['description'] ?? map['shopDescription'],
    shopLogo: map['shopLogo'],
    shopImages:
        map['shopImages'] != null ? List<String>.from(map['shopImages']) : [],
    banners: _safeStringList(map['banners'], mapKey: 'imageUrl'),
    insightImages: _safeStringList(map['insightImages'] ?? map['insights'], mapKey: 'imageUrl'),
    shopCardContentMode: map['shopCardContentMode']?.toString(),
    address: map['address'],
    weeklyTiming: map['weeklyTiming'],
    shopVerified: map['shopVerified'],
    isOpen: map['isOpen'],
    isDeleted: map['is_deleted'],
    createdAt: map['createdAt'],
    updatedAt: map['updatedAt'],
    shopLevel: map['shopLevel']?.toString(),
    activePackageId: map['activePackageId']?.toString(),
    packageStatus: map['packageStatus']?.toString(),
    packageExpiryDate:
    _shopExpiryFromFirestore(map['packageExpiryDate']),
    totalProductLimit: map['totalProductLimit'] is num
        ? (map['totalProductLimit'] as num).toInt()
        : int.tryParse(map['totalProductLimit']?.toString() ?? ''),

    /// 🔥 PARSE CATEGORY USAGE
    /* categoryUsage: map['categoryUsage'] != null
        ? Map<String, int>.from(map['categoryUsage'])
        : {
      "newInArea": 0,
      "premium": 0,
      "recommended": 0,
      "trending": 0,
    },

    /// 🔥 PARSE CATEGORY LIMITS
    categoryLimits: map['categoryLimits'] != null
        ? Map<String, int>.from(map['categoryLimits'])
        : {
      "newInArea": 0,
      "premium": 0,
      "recommended": 0,
      "trending": 0,
    },*/

    /* categoryUsage: map['categoryUsage'] != null
        ? (map['categoryUsage'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, (value as num).toInt()),
    )
        : {
      "newInArea": 0,
      "premium": 0,
      "recommended": 0,
      "trending": 0,
    },

    categoryLimits: map['categoryLimits'] != null
        ? (map['categoryLimits'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(key, (value as num).toInt()),
    )
        : {
      "newInArea": 0,
      "premium": 0,
      "recommended": 0,
      "trending": 0,
    },*/

    /// ✅ SAFE PARSING
    categoryUsage: _safeCategoryMap(map['categoryUsage']),
    categoryLimits: _safeCategoryMap(map['categoryLimits']),
  );



  int? get insightPhotoLimit {
    const keys = ['Insight', 'Insights', 'insight', 'insights', 'insightPhotos'];
    for (final key in keys) {
      if (categoryLimits.containsKey(key)) return categoryLimits[key] ?? 0;
    }
    return null;
  }

  List<String> get visibleInsightImages {
    final images = insightImages ?? const <String>[];
    final limit = insightPhotoLimit;
    if (limit == null || limit <= 0) return const <String>[];
    return images.take(limit).toList(growable: false);
  }

  /// National status comes only from this shop document's `shopLevel`.
  /// Package type, status and expiry are intentionally not checked.
  bool get isNationalShop => shopLevel?.trim().toLowerCase() == 'national';

  Map<String, dynamic> toMap() => {
    'shopId': shopId,
    'ownerId': ownerId,
    'referredBy': referredBy,
    'referredByUserId': referredByUserId,
    'shopName': shopName,
    'shopCategories': shopCategories,
    'subCategory': subCategory,
    'shopPhone': shopPhone,
    'email': email,
    'description': description,
    'shopLogo': shopLogo,
    'shopImages': shopImages,
    'banners': banners,
    'insightImages': insightImages,
    'shopCardContentMode': shopCardContentMode,
    'address': address,
    'weeklyTiming': weeklyTiming,
    'shopVerified': shopVerified,
    'isOpen': isOpen,
    'is_deleted': isDeleted,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    // Preserve an existing shopLevel on model round-trips; newly created
    // shops omit it. Shopkeepers cannot assign it under Firestore rules.
    if (shopLevel != null) 'shopLevel': shopLevel,

    /// 🔥 SAVE NEW FIELDS
    'categoryUsage': categoryUsage,
    'categoryLimits': categoryLimits,
  };
  bool hasActiveRechargeAt(DateTime now) {
    return activePackageId?.trim().isNotEmpty == true &&
        packageStatus?.trim().toLowerCase() == 'active' &&
        packageExpiryDate?.isAfter(now) == true;
  }

  bool get hasActiveRecharge =>
      hasActiveRechargeAt(DateTime.now());
}

Map<String, int> _safeCategoryMap(dynamic input) {
  const defaultMap = {
    "newInArea": 0,
    "premium": 0,
    "recommended": 0,
    "trending": 0,
  };

  final result = Map<String, int>.from(defaultMap);

  if (input is Map) {
    input.forEach((key, value) {
      result[key.toString()] =
          value is num ? value.toInt() : int.tryParse(value.toString()) ?? 0;
    });
  }

  return result;
}

List<String> _safeStringList(dynamic input, {String? mapKey}) {
  if (input is! Iterable) return <String>[];
  return input
      .map((item) {
        if (item is String) return item.trim();
        if (mapKey != null && item is Map && item[mapKey] != null) {
          return item[mapKey].toString().trim();
        }
        return '';
      })
      .where((value) => value.isNotEmpty)
      .toList();
}
DateTime? _shopExpiryFromFirestore(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  return null;
}
