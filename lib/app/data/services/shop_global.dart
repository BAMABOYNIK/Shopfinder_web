// lib/data/services/shop_global.dart

import '../models/shop_model.dart';

class ShopGlobal {
  // Private constructor
  ShopGlobal._privateConstructor();

  // Single instance - Singleton
  static final ShopGlobal _instance = ShopGlobal._privateConstructor();

  static ShopGlobal get instance => _instance;

  // Private variables
  String _shopId = '';
  String? _ownerId;
  String? _shopName;
  List<Map<String, dynamic>>? _shopCategories;
  String? _subCategory;
  String? _shopPhone;
  String? _email;
  String? _description;
  String? _shopLogo;
  List<String>? _shopImages;
  List<String>? _banners; // ← NEW: Banner images list
  List<String>? _insightImages;
  String? _shopCardContentMode;
  Map<String, dynamic>? _address;
  Map<String, dynamic>? _weeklyTiming;
  bool _shopVerified = false;
  bool _isOpen = true;
  bool _isDeleted = false;
  dynamic _createdAt;
  dynamic _updatedAt;

  // Full ShopModel
  ShopModel? _currentShop;

  // ========================
  // Getters
  // ========================
  String get shopId => _shopId;

  String? get ownerId => _ownerId;

  String? get shopName => _shopName;

  List<Map<String, dynamic>>? get shopCategories => _shopCategories;

  String? get subCategory => _subCategory;

  String? get shopPhone => _shopPhone;

  String? get email => _email;

  String? get description => _description;

  String? get shopLogo => _shopLogo;

  List<String>? get shopImages => _shopImages;

  List<String>? get banners => _banners; // ← NEW getter
  List<String>? get insightImages => _insightImages;
  String? get shopCardContentMode => _shopCardContentMode;
  Map<String, dynamic>? get address => _address;

  Map<String, dynamic>? get weeklyTiming => _weeklyTiming;

  bool get shopVerified => _shopVerified;

  bool get isOpen => _isOpen;

  bool get isDeleted => _isDeleted;

  dynamic get createdAt => _createdAt;

  dynamic get updatedAt => _updatedAt;

  ShopModel? get currentShop => _currentShop;

  // ========================
  // Set Full Shop
  // ========================
  void setShop(ShopModel shop) {
    _currentShop = shop;

    _shopId = shop.shopId;
    _ownerId = shop.ownerId;
    _shopName = shop.shopName;
    _shopCategories = List<Map<String, dynamic>>.from(
      shop.shopCategories ?? [],
    );
    _subCategory = shop.subCategory;
    _shopPhone = shop.shopPhone;
    _email = shop.email;
    _description = shop.description;
    _shopLogo = shop.shopLogo;
    _shopImages = shop.shopImages;
    _banners = shop.banners ?? []; // ← NEW: Set banners
    _insightImages = shop.insightImages ?? [];
    _shopCardContentMode = shop.shopCardContentMode;
    _address = shop.address;
    _weeklyTiming = shop.weeklyTiming;
    _shopVerified = shop.shopVerified ?? false;
    _isOpen = shop.isOpen ?? true;
    _isDeleted = shop.isDeleted ?? false;
    _createdAt = shop.createdAt;
    _updatedAt = shop.updatedAt;
  }

  // ========================
  // Update Individual Fields
  // ========================
  void updateShopName(String? value) => _shopName = value;

  void updateShopPhone(String? value) => _shopPhone = value;

  void updateShopEmail(String? value) => _email = value;

  void updateDescription(String? value) => _description = value;

  void updateShopLogo(String? value) => _shopLogo = value;

  void updateShopImages(List<String>? value) => _shopImages = value;

  void updateBanners(List<String>? value) => _banners = value; // ← NEW
  void updateInsightImages(List<String>? value) => _insightImages = value;
  void updateShopCardContentMode(String? value) => _shopCardContentMode = value;
  void updateAddress(Map<String, dynamic>? value) => _address = value;

  void updateWeeklyTiming(Map<String, dynamic>? value) => _weeklyTiming = value;

  void updateShopVerified(bool value) => _shopVerified = value;

  void updateIsOpen(bool value) => _isOpen = value;

  // ========================
  // Add Single Banner (Helper)
  // ========================
  void addBanner(String bannerUrl) {
    _banners ??= [];
    if (!_banners!.contains(bannerUrl)) {
      _banners!.add(bannerUrl);
    }
    refreshCurrentShop();
  }

  // ========================
  // Remove Banner (Helper)
  // ========================
  void removeBanner(String bannerUrl) {
    _banners?.remove(bannerUrl);
    refreshCurrentShop();
  }

  // ========================
  // Refresh ShopModel
  // ========================
  void refreshCurrentShop() {
    final previous = _currentShop;
    _currentShop = ShopModel(
      shopId: _shopId,
      ownerId: _ownerId,
      referredBy: previous?.referredBy,
      referredByUserId: previous?.referredByUserId,
      shopName: _shopName,
      shopCategories: _shopCategories,
      subCategory: _subCategory,
      shopPhone: _shopPhone,
      email: _email,
      description: _description,
      shopLogo: _shopLogo,
      shopImages: _shopImages,
      banners: _banners,
      insightImages: _insightImages,
      shopCardContentMode: _shopCardContentMode,
      address: _address,
      weeklyTiming: _weeklyTiming,
      shopVerified: _shopVerified,
      shopLevel: previous?.shopLevel,
      isOpen: _isOpen,
      isDeleted: _isDeleted,
      createdAt: _createdAt,
      updatedAt: _updatedAt,
      categoryUsage: previous?.categoryUsage ?? const {
        'newInArea': 0,
        'premium': 0,
        'recommended': 0,
        'trending': 0,
      },
      categoryLimits: previous?.categoryLimits ?? const {
        'newInArea': 0,
        'premium': 0,
        'recommended': 0,
        'trending': 0,
        'Insight': 0,
      },
    );
  }

  // ========================
  // Clear Shop (on logout or delete)
  // ========================
  void clear() {
    _shopId = '';
    _ownerId = null;
    _shopName = null;
    _shopCategories = null;
    _subCategory = null;
    _shopPhone = null;
    _email = null;
    _description = null;
    _shopLogo = null;
    _shopImages = null;
    _banners = null; // ← NEW: Clear banners
    _insightImages = null;
    _shopCardContentMode = null;
    _address = null;
    _weeklyTiming = null;
    _shopVerified = false;
    _isOpen = true;
    _isDeleted = false;
    _createdAt = null;
    _updatedAt = null;
    _currentShop = null;
  }

  // ========================
  // Helpers
  // ========================
  bool get hasShop => _shopId.isNotEmpty;

  bool get isShopVerified => _shopVerified;

  bool get hasBanners => _banners != null && _banners!.isNotEmpty; // ← NEW
  String get displayName => _shopName ?? "My Shop";

  String get displayAddress =>
      _address != null
          ? "${_address!['area']}, ${_address!['city']}"
          : "Location not set";
}
