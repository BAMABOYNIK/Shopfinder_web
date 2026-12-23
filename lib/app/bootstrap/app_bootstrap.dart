import 'dart:async';
import 'dart:ui';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../firebase_options.dart';

/// Centralized startup and uncaught-error handling.
class AppBootstrap {
  AppBootstrap._();

  /// Route otherwise unhandled platform errors through Flutter's existing
  /// reporting pipeline. Preserve any handler installed by the host.
  static void installErrorHandlers() {
    PlatformDispatcher.instance.onError ??= (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'uncaught asynchronous error',
      ));
      return true;
    };
  }

  static Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();

    installErrorHandlers();

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await _activateAppCheckWhenEnabled();
  }

  static Future<void> _activateAppCheckWhenEnabled() async {
    const enabled = bool.fromEnvironment(
      'ENABLE_APP_CHECK',
      defaultValue: false,
    );
    if (!enabled) return;

    const debugMode = bool.fromEnvironment(
      'APP_CHECK_DEBUG',
      defaultValue: false,
    );

    await FirebaseAppCheck.instance.activate(
      androidProvider:
          debugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
      appleProvider:
          debugMode ? AppleProvider.debug : AppleProvider.appAttest,
    );
    await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);
  }

  static Future<void> runGuarded(FutureOr<void> Function() body) async {
    await runZonedGuarded(
      () async => body(),
      (error, stack) {
        debugPrint('Uncaught zone error: $error\n$stack');
      },
    );
  }
}
