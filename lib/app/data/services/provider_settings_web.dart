import 'package:web/web.dart' as web;

// firebase_app_check_web 0.2.3 restores a provider during Firebase.initializeApp.
// Only forget the default app's reCAPTCHA provider selection. Leave tokens and auth alone.
// Recheck storage names after FlutterFire upgrades.
void forgetWebProviderSettings() {
  const prefix = 'FlutterFire-[DEFAULT]-recaptcha';
  for (final local in [true, false]) {
    try {
      final store = local ? web.window.localStorage : web.window.sessionStorage;
      final type = store.getItem('${prefix}Type');
      if (type == 'enterprise' || type == 'recaptcha-v3') {
        store.removeItem('${prefix}Type');
        store.removeItem('${prefix}SiteKey');
      }
    } catch (_) {
      // Browsers can deny storage. Let browsing continue.
    }
  }
}
