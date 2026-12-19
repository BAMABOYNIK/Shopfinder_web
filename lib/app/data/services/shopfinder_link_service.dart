import 'dart:async';

import 'package:shopfinder/app/config/app_branding.dart';
import 'package:app_links/app_links.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../modules/customer/customer_product_details_screen/shared_product_screen.dart';
import '../../modules/refferel_system/referrel_service.dart';
import '../../routes/app_routes.dart';
import 'product_sharing_service.dart';
import 'user_global.dart';
import 'customer_engagement_service.dart';
import '../models/shop_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Routes web URLs, Android/iOS app links, and existing referral URLs through
/// ONE handler. Web startup reads Uri.base (app_links isn't a browser router).
class ShopFinderLinkService {
  static const _productKey = 'pending_shared_product_id';
  static const _installCheckedKey = 'checked_product_install_referrer_v1';
  static const _referralKey = 'pending_shared_referral_code';
  static SharedPreferences? _prefs;
  static String? _pendingProductId;
  static bool _dashboardReady = false;
  static bool _openingProduct = false;
  static bool _initialized = false;
  static StreamSubscription<Uri>? _nativeSubscription;
  static Uri? _lastUri;
  static DateTime? _lastUriAt;

  static bool _isTrustedWebUrl(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    if (uri.scheme == 'http' &&
        uri.host != 'localhost' && uri.host != '127.0.0.1') return false;
    return uri.host == ProductSharingService.domain ||
        uri.host == AppBranding.webHost ||
        uri.host == 'shopfinderonline.web.app' ||
        uri.host == 'shopfinderonline.firebaseapp.com' ||
        (kIsWeb && uri.host == Uri.base.host && uri.port == Uri.base.port);
  }

  /// Web product landing uses `/?shared_product=...` to enter Flutter Web;
  /// native App Links use /product/ID, and custom scheme uses shopfinder://.
  static String? productIdFromUri(Uri uri) {
    if (uri.scheme == 'shopfinder' && uri.host == 'product' &&
        uri.pathSegments.length == 1) {
      final id = uri.pathSegments.single;
      return ProductSharingService.isValidProductId(id) ? id : null;
    }
    if (!_isTrustedWebUrl(uri)) return null;
    if (uri.pathSegments.length == 2 &&
        (uri.pathSegments.first == 'product' || uri.pathSegments.first == 'p')) {
      final id = uri.pathSegments[1];
      return ProductSharingService.isValidProductId(id) ? id : null;
    }
    if (uri.path == '/' || uri.path == '/index.html') {
      final id = uri.queryParameters['shared_product'];
      if (id != null && ProductSharingService.isValidProductId(id)) return id;
    }
    return null;
  }

  static String? referralCodeFromUri(Uri uri) {
    if (!_isTrustedWebUrl(uri)) return null;
    if (uri.path != '/register' && uri.path != '/' &&
        uri.path != '/index.html') return null;
    final code = (uri.queryParameters['ref_code'] ??
            uri.queryParameters['ref'] ?? '').trim().toUpperCase();
    return RegExp(r'^[A-Z0-9]{8}$').hasMatch(code) ? code : null;
  }

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _prefs = await SharedPreferences.getInstance();
    final product = _prefs!.getString(_productKey);
    if (product != null && ProductSharingService.isValidProductId(product)) {
      _pendingProductId = product;
    }
    final referral = _prefs!.getString(_referralKey);
    if (referral != null && RegExp(r'^[A-Z0-9]{8}$').hasMatch(referral)) {
      _shopReferral = referral;
      ReferralService.referralFromLink = referral;
      ReferralService.shouldNavigateToRegister = true;
    }
    if (kIsWeb) {
      // Browser navigation to links is a full load. Read the actual address,
      // including /register?ref_code= and /?shared_product=... .
      _receive(Uri.base);
    } else {
      final appLinks = AppLinks();
      _nativeSubscription = appLinks.uriLinkStream.listen(_receive,
        onError: (Object e) => debugPrint('App link error: $e'));
      try {
        final initial = await appLinks.getInitialLink();
        if (initial != null) _receive(initial);
      } catch (e) {
        debugPrint('Unable to read initial link: $e');
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        unawaited(_recoverAndroidInstallReferrer());
      }
    }
  }

  static Future<void> _recoverAndroidInstallReferrer() async {
    final prefs = _prefs;
    if (prefs == null || prefs.getBool(_installCheckedKey) == true) return;
    try {
      final details = await PlayInstallReferrer.installReferrer;
      final params = Uri.splitQueryString(details.installReferrer ?? '');
      final id = params['product_id'];
      if (_pendingProductId == null && id != null &&
          ProductSharingService.isValidProductId(id)) {
        _pendingProductId = id;
        await prefs.setString(_productKey, id);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(openPendingProduct());
        });
      }
      final code = (params['ref_code'] ?? params['ref'] ?? '').trim().toUpperCase();
      if (RegExp(r'^[A-Z0-9]{8}$').hasMatch(code) &&
          FirebaseAuth.instance.currentUser == null) {
        _shopReferral ??= code;
        ReferralService.referralFromLink = code;
        ReferralService.shouldNavigateToRegister = true;
        await prefs.setString(_referralKey, code);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _navigateToReferralRegistration();
        });
      }
      await prefs.setBool(_installCheckedKey, true);
    } catch (e) {
      debugPrint('Play Install Referrer unavailable: $e');
    }
  }

  static void _receive(Uri uri) {
    final now = DateTime.now();
    if (_lastUri == uri && _lastUriAt != null &&
        now.difference(_lastUriAt!).inSeconds < 2) return;
    _lastUri = uri;
    _lastUriAt = now;

    final productId = productIdFromUri(uri);
    if (productId != null) {
      _scanVersion++;
      _shopReferral = null;
      _pendingProductId = productId;
      if (_prefs != null) unawaited(_prefs!.setString(_productKey, productId));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(openPendingProduct());
      });
      return;
    }
    final code = referralCodeFromUri(uri);
    if (code != null) {
      if (_rejectReferralForLoggedInUser(code)) return;
      _queueShop(code, alreadySignedIn: false);
      ReferralService.handleDeepLink(Uri(
        path: '/register', queryParameters: {'ref_code': code}));
      if (_prefs != null) unawaited(_prefs!.setString(_referralKey, code));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToReferralRegistration();
      });
    }
  }

  /// Never send an existing signed-in user to another sign-up page.
  static bool _rejectReferralForLoggedInUser(String code) {
    if (Get.context == null || Get.currentRoute.isEmpty ||
        Get.currentRoute == AppRoutes.splashScreen ||
        FirebaseAuth.instance.currentUser == null) return false;
    unawaited(clearPendingReferral());
    _queueShop(code, alreadySignedIn: true);
    return true;
  }

  static void _navigateToReferralRegistration() {
    final code = ReferralService.referralFromLink;
    if (!ReferralService.shouldNavigateToRegister || code == null ||
        Get.context == null || Get.currentRoute.isEmpty ||
        Get.currentRoute == AppRoutes.splashScreen) return;
    if (_rejectReferralForLoggedInUser(code)) return;
    ReferralService.shouldNavigateToRegister = false;
    final args = {'ref_code': code, 'isShopkeeper': false};
    if (Get.currentRoute == AppRoutes.registerUser) {
      Get.offNamed(AppRoutes.registerUser, arguments: args);
    } else {
      Get.toNamed(AppRoutes.registerUser, arguments: args);
    }
  }

  static String? _shopReferral;
  static bool _shopChecksReady = false;
  static bool _scannedWhileSignedIn = false;
  // Keep every signed-in scan while the introduction or invitation is open.
  static final _scansBeforeHome = <String, String>{};
  static int _dashboardSession = 0;
  static int _scanVersion = 0;

  static void _queueShop(String code, {required bool alreadySignedIn}) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (alreadySignedIn && uid != null) _scansBeforeHome[code] = uid;
    _scanVersion++;
    _shopReferral = code;
    _scannedWhileSignedIn = alreadySignedIn;
    unawaited(_openPendingShop());
  }

  static void finishDashboardChecks({bool openedProduct = false}) {
    if (openedProduct) _shopReferral = null;
    _shopChecksReady = true;
    unawaited(_openPendingShop());
  }

  static Future<void> _openPendingShop() async {
    final code = _shopReferral;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!_shopChecksReady || !_dashboardReady ||
        uid == null || uid != UserGlobal.instance.userId) return;

    final scans = Map.of(_scansBeforeHome);
    _scansBeforeHome.clear();
    _shopReferral = null;
    final tasks = <Future<void>>[];
    for (final scan in scans.entries) {
      if (scan.key != code && scan.value == uid) {
        tasks.add(_resolveShop(scan.key, uid, follow: true, open: false));
      }
    }
    if (code != null && (scans[code] == null || scans[code] == uid)) {
      tasks.add(_resolveShop(code, uid, follow: _scannedWhileSignedIn, open: true));
    }
    await Future.wait(tasks);
  }

  static Future<void> _resolveShop(String code, String uid, {
    required bool follow, required bool open,
  }) async {
    final version = _scanVersion;
    final session = _dashboardSession;
    bool sameAccount() => session == _dashboardSession && _shopChecksReady &&
        FirebaseAuth.instance.currentUser?.uid == uid &&
        UserGlobal.instance.userId == uid;
    bool shouldOpen() => open && version == _scanVersion && sameAccount();
    try {
      final referrer = await ReferralService.getReferrerInfo(code, reportErrors: true);
      if (!sameAccount()) return;
      final ownerId = referrer?['userId'];
      if (ownerId != null && ownerId.isNotEmpty) {
        final shops = await FirebaseFirestore.instance.collection('shops')
            .where('ownerId', isEqualTo: ownerId).get();
        if (!sameAccount()) return;
        for (final document in shops.docs) {
          final shop = ShopModel.fromMap(document.data());
          if (shop.isDeleted == true || !shop.hasActiveRecharge) continue;
          var followFailed = false;
          if (follow && ownerId != uid) {
            try {
              await CustomerEngagementService.instance.followShop(document.id, source: 'qr');
            } catch (_) {
              followFailed = true;
            }
          }
          if (!shouldOpen()) return;
          Get.toNamed(AppRoutes.customersShopDetails, preventDuplicates: false,
              arguments: {'shopId': document.id, 'qrTag': 'qr-shop-$version'});
          if (followFailed) {
            Get.snackbar('Could not follow this shop', 'Tap Follow on the shop page to try again.');
          }
          return;
        }
      }
      if (follow && shouldOpen()) ReferralService.showAlreadyLoggedInMessage();
    } catch (error) {
      if (shouldOpen()) {
        Get.snackbar('Unable to open shop', 'Please scan the QR code again.');
      }
    }
  }

  static void setDashboardReady(bool ready) {
    _dashboardReady = ready;
    if (!ready) {
      _dashboardSession++;
      _scansBeforeHome.clear();
      _shopChecksReady = false;
      _scanVersion++;
      _shopReferral = null;
    }
  }

  static void handleRestoredSignedInReferral(String code) {
    _queueShop(code, alreadySignedIn: true);
  }

  /// Open the exact product after dashboard/login is ready. Keep pending ID
  /// until then, including browser reloads and sign-in redirects.
  static Future<bool> openPendingProduct() async {
    final id = _pendingProductId;
    if (id == null || !_dashboardReady || _openingProduct ||
        UserGlobal.instance.currentUser == null || Get.context == null) return false;
    _openingProduct = true;
    try {
      Get.to<void>(() => SharedProductScreen(productId: id),
        preventDuplicates: false);
      _pendingProductId = null;
      await _prefs?.remove(_productKey);
      return true;
    } catch (e) {
      debugPrint('Could not open shared product: $e');
      return false;
    } finally {
      _openingProduct = false;
    }
  }

  static Future<void> clearPendingReferral() async {
    ReferralService.referralFromLink = null;
    ReferralService.manualReferralCode = null;
    ReferralService.shouldNavigateToRegister = false;
    await _prefs?.remove(_referralKey);
  }
}
