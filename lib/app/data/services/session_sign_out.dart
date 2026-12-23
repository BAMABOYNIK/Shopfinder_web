import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'firebase_auth_service.dart';
import 'hive_service.dart';
import 'shop_global.dart';
import 'user_global.dart';

/// Concurrent taps must share a single sign-out and cache cleanup.
class SessionSignOut {
  static Future<bool>? _pending;

  static Future<bool> run() =>
      _pending ??= _clear().whenComplete(() { _pending = null; });

  static Future<bool> _clear() async {
    try {
      await FirebaseAuthService().logout();
    } catch (_) {
      return false;
    }
    if (FirebaseAuth.instance.currentUser != null) return false;
    UserGlobal.instance.clear();
    ShopGlobal.instance.clear();
    try {
      await Future.wait([HiveService.clearCustomer(), HiveService.clearShopkeeper()]);
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'session cache cleanup',
      ));
    }
    return FirebaseAuth.instance.currentUser == null;
  }
}
