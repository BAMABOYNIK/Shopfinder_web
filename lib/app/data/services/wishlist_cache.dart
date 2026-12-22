import 'dart:async';
import 'dart:collection';

typedef Heart = ({bool saved, bool busy});
typedef FetchHearts =
    Future<Set<String>> Function(String uid, List<String> ids);

/// Shared by visible cards. An inactive account never shares entries with another.
class WishlistCache {
  WishlistCache(this.fetch, {this.ttl = const Duration(minutes: 2)});
  final FetchHearts fetch;
  final Duration ttl;
  final _values = LinkedHashMap<String, ({bool saved, DateTime until})>();
  final _watchers = <String, Set<MultiStreamController<Heart>>>{};
  final _pending = <String>{};
  final _reading = <String, Object>{};
  final _saving = <String, bool>{};
  Timer? _timer;
  String? _uid;
  int _epoch = 0;
  void account(String? uid) {
    if (uid == _uid) return;
    _epoch++;
    _uid = uid;
    _timer?.cancel();
    _timer = null;
    _values.clear();
    _pending.clear();
    _reading.clear();
    _saving.clear();
    for (final id in _watchers.keys) {
      _notify(id);
      _queue(id);
    }
  }

  Heart _state(String id) => (
    saved: _saving[id] ?? _values[id]?.saved ?? false,
    busy: _saving.containsKey(id),
  );
  void _notify(String id) {
    final state = _state(id);
    _watchers[id]?.forEach((sink) => sink.add(state));
  }

  Stream<Heart> watch(String id) =>
      Stream<Heart>.multi((sink) {
        (_watchers[id] ??= {}).add(sink);
        sink.onCancel = () {
          _watchers[id]?.remove(sink);
          if (_watchers[id]?.isEmpty == true) {
            _watchers.remove(id);
            _pending.remove(id);
            _trim();
          }
        };
        sink.add(_state(id));
        _queue(id);
      }).distinct();

  void _queue(String id) {
    if (_uid == null ||
        id.isEmpty ||
        _saving.containsKey(id) ||
        _reading.containsKey(id))
      return;
    if (_values[id]?.until.isAfter(DateTime.now()) == true) return;
    _pending.add(id);
    _timer ??= Timer(const Duration(milliseconds: 35), _flush);
  }

  void _flush() {
    _timer = null;
    final uid = _uid;
    if (uid == null) return;
    while (_pending.isNotEmpty) {
      final ids = _pending.take(30).toList();
      _pending.removeAll(ids);
      final token = Object();
      for (final id in ids) {
        _reading[id] = token;
      }
      unawaited(_batch(uid, ids, token));
    }
  }

  Future<void> _batch(String uid, List<String> ids, Object token) async {
    try {
      final matches = await fetch(uid, ids);
      for (final id in ids) {
        if (_reading[id] == token) remember(uid, id, matches.contains(id));
      }
    } catch (_) {
      // Do not cache failed reads as negative results.
    } finally {
      for (final id in ids) {
        if (_reading[id] == token) _reading.remove(id);
      }
    }
  }

  void _trim() {
    if (_values.length <= 512) return;
    final stale =
        _values.keys
            .where((k) => !_watchers.containsKey(k))
            .take(_values.length - 512)
            .toList();
    for (final k in stale) {
      _values.remove(k);
    }
  }

  void remember(String uid, String id, bool saved) {
    if (_uid != uid || _saving.containsKey(id)) return;
    _pending.remove(id);
    _reading.remove(id);
    _values.remove(id);
    _values[id] = (saved: saved, until: DateTime.now().add(ttl));
    _trim();
    _notify(id);
  }

  Future<bool> toggle(
    String uid,
    String id,
    Future<bool> Function() write,
  ) async {
    if (uid != _uid || _saving.containsKey(id))
      throw StateError('Wishlist state changed. Try again.');
    final epoch = _epoch;
    _pending.remove(id);
    _reading.remove(id);
    _saving[id] = !_state(id).saved;
    _notify(id);
    try {
      final saved = await write();
      if (epoch == _epoch) {
        _saving.remove(id);
        remember(uid, id, saved);
      }
      return saved;
    } catch (_) {
      if (epoch == _epoch) {
        _saving.remove(id);
        _notify(id);
        if (_watchers.containsKey(id)) _queue(id);
      }
      rethrow;
    }
  }
}
