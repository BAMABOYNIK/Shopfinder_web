import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/modules/customer/resource_pages.dart';

void main() {
  Widget view(Future<Slice<int, int>> Function(int?, int) query) => MaterialApp(
    home: Scaffold(
      body: Suggestions<int, int>(
        fetch: query,
        identity: (n) => '$n',
        action: 'More',
        loading: () => const Text('Waiting'),
        content: (items, more) => Text(items.join(',')),
      ),
    ),
  );
  testWidgets(
    'empty filtered page permits another fetch and short final page stops',
    (t) async {
      final cursors = <int?>[];
      await t.pumpWidget(
        view((after, n) async {
          expect(n, 10);
          cursors.add(after);
          if (after == null) return (items: <int>[], next: 10);
          if (after == 10) return (items: [11, 12], next: 20);
          return (items: [12, 21], next: null);
        }),
      );
      await t.pumpAndSettle();
      expect(cursors, [null]);
      for (int i = 0; i < 2; i++) {
        await t.tap(find.text('More'));
        await t.pumpAndSettle();
      }
      expect(cursors, [null, 10, 20]);
      expect(find.text('11,12,21'), findsOneWidget);
      expect(find.text('More'), findsNothing);
    },
  );
  testWidgets(
    'failed fetch retries the same cursor and keeps existing results',
    (t) async {
      int calls = 0;
      await t.pumpWidget(
        view((after, n) async {
          if (after == null) return (items: [1], next: 10);
          expect(after, 10);
          if (++calls == 1) throw StateError('offline');
          return (items: [2], next: null);
        }),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('More'));
      await t.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      await t.tap(find.textContaining('Retry'));
      await t.pumpAndSettle();
      expect(find.text('1,2'), findsOneWidget);
    },
  );
  testWidgets('closing while waiting does not update disposed widget', (
    t,
  ) async {
    final c = Completer<Slice<int, int>>();
    await t.pumpWidget(view((_, n) => c.future));
    await t.pumpWidget(const SizedBox());
    c.complete((items: [1], next: null));
    await t.pump();
    expect(t.takeException(), isNull);
  });
  test(
    'live history only adds requested cursors and replaces shifted pages',
    () async {
      final slots = <StreamController<LiveSlice<int>>>[];
      final after = <int?>[];
      final history = HistoryWindow<int>(
        (cursor, n) {
          expect(n, 10);
          after.add(cursor);
          slots.add(StreamController<LiveSlice<int>>(sync: true));
          return slots.last.stream;
        },
        (v) => v,
        () {},
        () => fail('unexpected error'),
      );
      history.request(10);
      final page = List.generate(10, (i) => i + 1);
      slots.first.add((rows: page, confirmed: false));
      expect(history.busy, isTrue);
      slots.first.add((rows: page, confirmed: true));
      expect(after, [null]);
      history.request(20);
      history.request(20);
      expect(after, [null, 10]);
      slots.last.add((rows: [11, 12], confirmed: true));
      expect(history.more, isFalse);
      slots.first.add((rows: page, confirmed: true));
      expect(after, [null, 10]);
      slots.first.add((rows: List.generate(10, (i) => i), confirmed: true));
      expect(after, [null, 10, 9]);
      expect(slots[1].hasListener, isFalse);
      slots.last.add((rows: [10, 11, 12], confirmed: true));
      expect(history.rows, List.generate(13, (i) => i));
      history.close();
      expect(slots.every((s) => !s.hasListener), isTrue);
      for (final s in slots) {
        await s.close();
      }
    },
  );
  test('history handles failed subscriptions and cancellation', () async {
    int errors = 0;
    final window = HistoryWindow<int>(
      (_, n) => Stream.error(StateError('offline')),
      (v) => v,
      () {},
      () => errors++,
    );
    window.request(10);
    await Future<void>.delayed(Duration.zero);
    expect(errors, 1);
    window.close();
    window.request(20);
    expect(window.rows, isEmpty);
  });
}
