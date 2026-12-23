import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:flutter/material.dart';

typedef HistoryBatch<T> = ({List<T> rows, bool confirmed});

/// Each visible page keeps its own cursor. Status-only changes do not
/// restart older pages. A moved boundary invalidates downstream cursors.
class HistoryPages<T> extends StatefulWidget {
  const HistoryPages({
    super.key,
    required this.watch,
    required this.identity,
    required this.boundary,
    required this.card,
    required this.empty,
    this.matches,
    this.loading,
    this.inline = false,
    this.filter = 'all',
  });
  static const size = 10;
  final Widget empty;
  final Widget Function()? loading;
  final bool Function(T)? matches;
  final bool inline;
  final String filter;
  final Stream<HistoryBatch<T>> Function(T? after, int limit) watch;
  final String Function(T) identity;
  final Object Function(T) boundary;
  final Widget Function(T) card;
  @override
  State<HistoryPages<T>> createState() => _HistoryPagesState<T>();
}

class _Page<T> {
  _Page(this.after);
  final T? after;
  StreamSubscription<HistoryBatch<T>>? subscription;
  HistoryBatch<T>? batch;
  bool failed = false;
}

class _HistoryPagesState<T> extends State<HistoryPages<T>> {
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
      page.subscription = widget.watch(after, HistoryPages.size).listen((
        batch,
      ) {
        final i = pages.indexOf(page);
        if (!mounted || i < 0) return;
        setState(() {
          page.batch = batch;
          page.failed = false;
          if (!batch.confirmed) return;
          if (batch.rows.length < HistoryPages.size) {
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

  void queue(_Page<T> page, HistoryBatch<T> batch) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent == false ||
          pages.last != page ||
          page.batch != batch ||
          page.failed)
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
    final rows =
        unique.values.where((v) => widget.matches?.call(v) ?? true).toList();
    final last = pages.last;
    final batch = last.batch;
    final busy = batch == null && !last.failed;
    final more =
        batch != null &&
        batch.confirmed &&
        batch.rows.length == HistoryPages.size;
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
                child: const Text('Unable to load history. Retry'),
              )
              : const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
    );
    if (rows.isEmpty) {
      if (last.failed) return footer();
      if (more) queue(last, batch);
      if (busy || more) return widget.loading?.call() ?? footer();
      return widget.empty;
    }
    if (widget.inline) {
      return Column(
        children: [
          for (final row in rows)
            Padding(
              key: ValueKey(widget.identity(row)),
              padding: const EdgeInsets.only(bottom: 10),
              child: widget.card(row),
            ),
          if (busy || last.failed) footer(),
          if (more) _NearEnd(() => queue(last, batch)),
        ],
      );
    }
    return ListView.separated(
      key: ValueKey(widget.filter),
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

typedef HistoryDoc = QueryDocumentSnapshot<Map<String, dynamic>>;

Widget liveHistory({
  required String collection,
  required String field,
  required String? owner,
  required Widget Function(HistoryDoc) card,
  required Widget empty,
  bool Function(HistoryDoc)? matches,
  String filter = 'all',
  bool inline = false,
  Widget Function()? loading,
}) {
  if (owner == null || owner.isEmpty) return empty;
  final base = FirebaseFirestore.instance
      .collection(collection)
      .where(field, isEqualTo: owner)
      .orderBy('createdAt', descending: true);
  return HistoryPages<HistoryDoc>(
    key: ValueKey((collection, field, owner)),
    filter: filter,
    matches: matches,
    empty: empty,
    loading: loading,
    inline: inline,
    identity: (d) => d.id,
    boundary: (d) => (d.id, d.data()['createdAt']),
    watch: (after, n) {
      final query = after == null ? base : base.startAfterDocument(after);
      return query
          .limit(n)
          .snapshots(includeMetadataChanges: true)
          .map(
            (s) => (
              rows: s.docs,
              confirmed:
                  !s.metadata.isFromCache && !s.metadata.hasPendingWrites,
            ),
          );
    },
    card: card,
  );
}

// A shrink-wrapped list builds every child. Measure the outer scroll position
// instead of using item creation as a signal to fetch every recharge.
class _NearEnd extends StatefulWidget {
  const _NearEnd(this.load);
  final VoidCallback load;
  @override
  State<_NearEnd> createState() => _NearEndState();
}

class _NearEndState extends State<_NearEnd> {
  ScrollPosition? position;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    position?.removeListener(check);
    position = Scrollable.maybeOf(context)?.position;
    position?.addListener(check);
  }

  void check() {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    final p = position;
    if (p != null && p.hasContentDimensions && p.extentAfter < 480)
      widget.load();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) check();
    });
    return const SizedBox(height: 1);
  }

  @override
  void dispose() {
    position?.removeListener(check);
    super.dispose();
  }
}
