import 'dart:async';

/// The shop snapshot starts the initial catalogue load. Subsequent shop
/// metadata updates must never start another product query by themselves.
class DashboardFeed<T extends Object> {
  DashboardFeed({
    required this.subscribe,
    required this.apply,
    required this.products,
    required this.failed,
  });
  final Stream<T?> Function(String) subscribe;
  final void Function(T?) apply;
  final Future<void> Function(String) products;
  final void Function(Object) failed;
  StreamSubscription<T?>? _sub;
  String? _id;
  bool _present = false;
  bool _closed = false;
  int _generation = 0;
  Future<void>? _pending;
  Future<void> get settled => _pending ?? Future<void>.value();
  bool active(String id) => !_closed && id == _id && _present;

  void watch(String id) {
    if (_closed || (_id == id && _sub != null)) return;
    final token = ++_generation;
    _sub?.cancel();
    _sub = null;
    if (_id != null && _id != id) {
      _present = false;
      _pending = null;
      apply(null);
    }
    _id = id;
    void error(Object e) {
      if (token != _generation) return;
      ++_generation;
      _sub?.cancel();
      _sub = null;
      failed(e);
    }

    try {
      final sub = subscribe(id).listen(
        (value) {
          if (token != _generation) return;
          try {
            final initial = !_present;
            _present = value != null;
            if (value == null) _pending = null;
            apply(value);
            if (initial && value != null) unawaited(refresh(id));
          } catch (e) {
            error(e);
          }
        },
        onError: error,
        onDone: () => error(StateError('Shop stream ended')),
        cancelOnError: true,
      );
      if (token == _generation) {
        _sub = sub;
      } else {
        sub.cancel();
      }
    } catch (e) {
      error(e);
    }
  }

  Future<void> refresh(String id) {
    if (_closed) return Future.value();
    watch(id);
    if (!active(id)) return Future.value();
    final running = _pending;
    if (running != null) return running;
    late Future<void> job;
    job = Future<void>.sync(() => products(id))
        .catchError((Object e) {
          if (active(id) && identical(job, _pending)) failed(e);
        })
        .whenComplete(() {
          if (identical(job, _pending)) _pending = null;
        });
    return _pending = job;
  }

  void dispose() {
    _closed = true;
    ++_generation;
    _sub?.cancel();
    _sub = null;
    _pending = null;
  }
}
