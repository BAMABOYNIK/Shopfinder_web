import 'dart:async';
import 'package:flutter/material.dart';

typedef OrderBatch<T> = ({List<T> rows, bool confirmed});

/// Each visible page keeps its own cursor. Status-only changes do not
/// restart older pages. A moved boundary invalidates downstream cursors.
class OrderPages<T> extends StatefulWidget {
  const OrderPages({
    super.key,
    required this.watch,
    required this.identity,
    required this.boundary,
    required this.card,
  });
  static const size = 10;
  final Stream<OrderBatch<T>> Function(T? after, int limit) watch;
  final String Function(T) identity;
  final Object Function(T) boundary;
  final Widget Function(T) card;
  @override
  State<OrderPages<T>> createState() => _OrderPagesState<T>();
}

class _Page<T> {
  _Page(this.after);
  final T? after;
  StreamSubscription<OrderBatch<T>>? subscription;
  OrderBatch<T>? batch;
  bool failed = false;
}

class _OrderPagesState<T> extends State<OrderPages<T>> {
  final pages = <_Page<T>>[];
  int requested = 1;
  @override
  void initState() {
    super.initState();
    open(null);
  }

  void trim(int count) {
    while (pages.length > count) {
      pages.removeLast().subscription?.cancel();
    }
  }

  @override
  void dispose() {
    trim(0);
    super.dispose();
  }

  void open(T? after) {
    final page = _Page<T>(after);
    pages.add(page);
    void fail(Object e) {
      final i = pages.indexOf(page);
      if (!mounted || i < 0) return;
      setState(() {
        trim(i + 1);
        page.failed = true;
        page.batch = null;
      });
    }

    try {
      page.subscription = widget.watch(after, OrderPages.size).listen((batch) {
        final i = pages.indexOf(page);
        if (!mounted || i < 0) return;
        setState(() {
          page.batch = batch;
          page.failed = false;
          if (!batch.confirmed) return;
          if (batch.rows.length < OrderPages.size) {
            trim(i + 1);
            requested = pages.length;
            return;
          }
          final cursor = batch.rows.last;
          if (pages.length > i + 1 &&
              widget.boundary(pages[i + 1].after as T) !=
                  widget.boundary(cursor))
            trim(i + 1);
          if (pages.length == i + 1 && requested > pages.length) open(cursor);
        });
      }, onError: fail);
    } catch (e) {
      scheduleMicrotask(() => fail(e));
    }
  }

  void queue(_Page<T> page, OrderBatch<T> batch) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || pages.last != page || page.batch != batch || page.failed)
        return;
      setState(() {
        requested = pages.length + 1;
        open(batch.rows.last);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final unique = <String, T>{};
    for (final p in pages) {
      final batch = p.batch;
      if (batch != null)
        for (final row in batch.rows) {
          unique.putIfAbsent(widget.identity(row), () => row);
        }
    }
    final rows = unique.values.toList();
    final last = pages.last;
    final batch = last.batch;
    final busy = batch == null && !last.failed;
    final more =
        batch != null &&
        batch.confirmed &&
        batch.rows.length == OrderPages.size;
    Widget footer() => Center(
      child:
          last.failed
              ? TextButton(
                onPressed: () {
                  setState(() {
                    trim(pages.length - 1);
                    open(last.after);
                  });
                },
                child: const Text('Unable to load orders. Retry'),
              )
              : const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
    );
    if (rows.isEmpty)
      return busy || last.failed
          ? footer()
          : const Center(
            child: Text('You do not have any order requests yet.'),
          );
    return ListView.separated(
      cacheExtent: 0,
      padding: const EdgeInsets.all(12),
      itemCount: rows.length + ((busy || last.failed) ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        if (i == rows.length) return footer();
        if (more && i >= rows.length - 5) queue(last, batch);
        final row = rows[i];
        return KeyedSubtree(
          key: ValueKey(widget.identity(row)),
          child: widget.card(row),
        );
      },
    );
  }
}
