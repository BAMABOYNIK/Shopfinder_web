import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Prevents an accidental Back press from closing a root screen.
///
/// Press once to arm the sequence, press again within two seconds to display
/// the exit prompt, then press a third time while the prompt is visible to exit.
class ThreePressExitScope extends StatefulWidget {
  const ThreePressExitScope({
    super.key,
    required this.child,
    this.shouldHandleBack,
  });

  final Widget child;

  /// Return false when the Back press was handled by the child (for example,
  /// when moving a bottom-navigation shell back to its Home tab).
  final FutureOr<bool> Function()? shouldHandleBack;

  @override
  State<ThreePressExitScope> createState() => _ThreePressExitScopeState();
}

class _ThreePressExitScopeState extends State<ThreePressExitScope> {
  static const Duration _exitWindow = Duration(seconds: 2);
  static const double _messageWidth = 190;
  static const MethodChannel _vibrationChannel = MethodChannel(
    'com.codenest.shopfinder/app_vibration',
  );

  Timer? _resetTimer;
  DateTime? _firstPressAt;
  DateTime? _messageExpiresAt;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _resetSequence() {
    _resetTimer?.cancel();
    _resetTimer = null;
    _firstPressAt = null;
    _messageExpiresAt = null;
  }

  void _scheduleReset() {
    _resetTimer?.cancel();
    _resetTimer = Timer(_exitWindow, _resetSequence);
  }

  void _showExitMessage() {
    final messenger = ScaffoldMessenger.of(context);

    // Do not await: the motor starts in parallel with the message animation.
    unawaited(_vibrateForExitPrompt());
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
            'Press back to exit',
            textAlign: TextAlign.center,
            maxLines: 1,
            style: TextStyle(
              color: Colors.black,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          width: _messageWidth,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: Colors.white,
          elevation: 8,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: _exitWindow,
        ),
      );
  }

  Future<void> _vibrateForExitPrompt() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      await HapticFeedback.vibrate();
      return;
    }

    try {
      await _vibrationChannel.invokeMethod<void>('vibrateExitPrompt');
    } on PlatformException {
      await HapticFeedback.vibrate();
    } on MissingPluginException {
      await HapticFeedback.vibrate();
    }
  }

  Future<void> _handleBackPress(bool didPop) async {
    if (didPop) return;

    final backDecision = widget.shouldHandleBack?.call() ?? true;
    final shouldHandle = backDecision is Future<bool>
        ? await backDecision
        : backDecision;
    if (!shouldHandle || !mounted) return;

    final now = DateTime.now();
    final messageExpiresAt = _messageExpiresAt;

    if (messageExpiresAt != null && now.isBefore(messageExpiresAt)) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      _resetSequence();
      await SystemNavigator.pop();
      return;
    }

    final firstPressAt = _firstPressAt;
    if (firstPressAt == null || now.difference(firstPressAt) > _exitWindow) {
      _firstPressAt = now;
      _messageExpiresAt = null;
      _scheduleReset();
      return;
    }

    _messageExpiresAt = now.add(_exitWindow);
    _showExitMessage();
    _scheduleReset();
  }

  @override
  Widget build(BuildContext context) {
    // On Web, let Safari/Chrome own browser history and the Back gesture.
    // The three-press-to-exit behavior is only meaningful for installed apps.
    if (kIsWeb) return widget.child;

    return PopScope(
      canPop: false,
      onPopInvoked: _handleBackPress,
      child: widget.child,
    );
  }
}
