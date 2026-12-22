import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'provider_settings_stub.dart'
    if (dart.library.js_interop) 'provider_settings_web.dart';

class WebUploadCheck {
  static const onDemand = bool.fromEnvironment('WEB_APP_CHECK_ON_DEMAND');
  static const siteKey = String.fromEnvironment('FIREBASE_APP_CHECK_WEB_KEY');
  static Future<void>? _active;
  static Future<void>? _checking;

  static void beforeFirebase() {
    if (kIsWeb && onDemand && siteKey.isNotEmpty) forgetWebProviderSettings();
  }

  static Future<void> startup() async {
    if (kIsWeb && !onDemand && siteKey.isNotEmpty) await _activateOnce();
  }

  static Future<void> _activateOnce() => _active ??= _activate();

  static Future<void> _activate() async {
    try {
      await FirebaseAppCheck.instance.activate(
        webProvider: ReCaptchaEnterpriseProvider(siteKey),
      );
      await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(!onDemand);
    } catch (_) {
      _active = null;
      rethrow;
    } finally {
      if (onDemand) forgetWebProviderSettings();
    }
  }

  static Future<void> beforeUpload() async {
    if (!kIsWeb) return;
    if (siteKey.trim().isEmpty) {
      throw Exception('Web uploads require a configured App Check site key.');
    }
    await (_checking ??= _verify().whenComplete(() => _checking = null));
  }

  static Future<void> _verify() async {
    try {
      await _activateOnce();
      final token = await FirebaseAppCheck.instance
          .getToken(false)
          .timeout(const Duration(seconds: 30));
      if (token == null || token.isEmpty)
        throw StateError('No App Check token');
    } catch (_) {
      throw Exception(
        'Upload verification failed. Check your connection and retry.',
      );
    }
  }
}
