import 'dart:async';
import 'package:flutter/widgets.dart';

class SharedWork {
  Future<bool>? _pending;
  Future<bool> run(Future<bool> Function() read) =>
      _pending ??= Future.sync(read).whenComplete(() {
        _pending = null;
      });
}

class ForegroundPoller {
  ForegroundPoller(this.poll);
  final void Function() poll;
  bool _signedIn = false, _visible = false;
  Timer? _timer;
  bool get active => _signedIn && _visible;
  set signedIn(bool value) {
    _signedIn = value;
    _sync();
  }

  void lifecycle(AppLifecycleState? state) {
    _visible =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    _sync();
  }

  void _sync() {
    if (!active) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(seconds: 3), (_) => poll());
    }
  }
}

/// Session-only suppression. No user or token data is persisted here.
class TokenEvents {
  Future<void> _tail = Future.value();
  Future<void> enqueue(Future<void> Function() operation) {
    return _tail = _tail.then((_) => operation()).catchError((Object error) {
      debugPrint('Push registration deferred: ${error.runtimeType}');
    });
  }

  String? _uid, _token;
  DateTime? _checked;
  void clear() {
    _uid = _token = null;
    _checked = null;
  }

  void mark(String uid, String token, {DateTime? now}) {
    _uid = uid;
    _token = token;
    _checked = now ?? DateTime.now();
  }

  bool recent(String uid, String? token, {DateTime? now}) {
    if (_uid != uid || token != _token || _checked == null) return false;
    final age = (now ?? DateTime.now()).difference(_checked!);
    return !age.isNegative && age < const Duration(minutes: 30);
  }
}
