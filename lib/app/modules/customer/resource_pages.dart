import 'dart:async';
import 'package:flutter/material.dart';

typedef Slice<T, C> = ({List<T> items, C? next});

class Suggestions<T, C> extends StatefulWidget {
  const Suggestions({
    super.key,
    required this.fetch,
    required this.identity,
    required this.content,
    required this.loading,
    required this.action,
  });
  final Future<Slice<T, C>> Function(C?, int) fetch;
  final String Function(T) identity;
  final Widget Function(List<T>, bool) content;
  final Widget Function() loading;
  final String action;
  @override
  State<Suggestions<T, C>> createState() => _SuggestionsState<T, C>();
}

class _SuggestionsState<T, C> extends State<Suggestions<T, C>> {
  final items = <String, T>{};
  C? cursor;
  bool busy = false, started = false, failed = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (busy || (started && cursor == null)) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final result = await widget.fetch(cursor, 10);
      if (!mounted) return;
      for (final item in result.items) {
        items.putIfAbsent(widget.identity(item), () => item);
      }
      cursor = result.next;
      started = true;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!started && busy) return widget.loading();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (started) widget.content(items.values.toList(), cursor != null),
        if (busy)
          const Center(child: CircularProgressIndicator())
        else if (failed || cursor != null)
          Center(
            child: OutlinedButton(
              onPressed: load,
              child: Text(
                failed
                    ? 'Could not load recommendations. Retry'
                    : widget.action,
              ),
            ),
          ),
      ],
    );
  }
}

typedef LiveSlice<T> = ({List<T> rows, bool confirmed});

class _Slot<T> {
  StreamSubscription<LiveSlice<T>>? sub;
  List<T> rows = [];
  bool ready = false;
}

/// Reopen downstream pages only when their cursor changes.
class HistoryWindow<T extends Object> {
  HistoryWindow(this.watch, this.boundary, this.changed, this.error);
  final Stream<LiveSlice<T>> Function(T?, int) watch;
  final Object Function(T) boundary;
  final void Function() changed, error;
  final _pages = <_Slot<T>>[];
  int target = 10;
  bool closed = false;
  List<T> get rows => _pages.expand((p) => p.rows).toList();
  bool get busy => _pages.isEmpty || !_pages.last.ready;
  bool get more => _pages.isNotEmpty && _pages.last.rows.length == 10;
  void _trim(int keep) {
    while (_pages.length > keep) {
      _pages.removeLast().sub?.cancel();
    }
  }

  void close() {
    closed = true;
    _trim(0);
  }

  void request(int n) {
    if (closed) return;
    target = n;
    if (_pages.isEmpty) {
      _open(null);
    } else if (!busy && more && _pages.length * 10 < n) {
      _open(_pages.last.rows.last);
    }
  }

  void _open(T? after) {
    final slot = _Slot<T>();
    _pages.add(slot);
    void fail(Object e) {
      if (!closed && _pages.contains(slot)) error();
    }

    try {
      slot.sub = watch(after, 10).listen((event) {
        final i = _pages.indexOf(slot);
        if (closed || i < 0) return;
        if (!event.confirmed && slot.ready) return;
        final old = slot.rows.isEmpty ? null : boundary(slot.rows.last);
        slot.rows = event.rows;
        slot.ready = event.confirmed;
        if (event.confirmed) {
          if (slot.rows.length < 10 || old != boundary(slot.rows.last))
            _trim(i + 1);
          request(target);
        }
        changed();
      }, onError: fail);
    } catch (e) {
      scheduleMicrotask(() => fail(e));
    }
  }
}
