import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/modules/customer/customer_orders/order_pages.dart';

void main() {
  final streams = <StreamController<OrderBatch<int>>>[];
  final cursors = <int?>[];
  setUp(() {
    streams.clear();
    cursors.clear();
  });
  Widget build([String user = 'first']) => MaterialApp(
    home: Scaffold(
      body: SizedBox(
        height: 340,
        child: OrderPages<int>(
          key: ValueKey(user),
          watch: (after, n) {
            expect(n, 10);
            cursors.add(after);
            final c = StreamController<OrderBatch<int>>();
            streams.add(c);
            return c.stream;
          },
          identity: (v) => '$v',
          boundary: (v) => v,
          card: (v) => SizedBox(height: 90, child: Text('Order $v')),
        ),
      ),
    ),
  );
  Future<void> send(
    WidgetTester t,
    int i,
    int start,
    int length, {
    bool confirmed = true,
  }) async {
    streams[i].add((
      rows: List.generate(length, (j) => start + j),
      confirmed: confirmed,
    ));
    await t.pump();
    await t.pump();
  }

  Future<void> scroll(WidgetTester t) async {
    await t.drag(find.byType(ListView), const Offset(0, -300));
    await t.pump();
    await t.pump();
  }

  testWidgets(
    'Only page one at open, prefetch on sixth, short final page stops',
    (t) async {
      await t.pumpWidget(build());
      await send(t, 0, 1, 10);
      expect(cursors, [null]);
      await scroll(t);
      expect(cursors, [null, 10]);
      await send(t, 1, 11, 3);
      for (var i = 0; i < 4; i++) {
        await scroll(t);
      }
      expect(find.text('Order 13'), findsOneWidget);
      expect(cursors, [null, 10]);
    },
  );
  testWidgets(
    'Status refresh keeps cursor, inserted order replaces older listener',
    (t) async {
      await t.pumpWidget(build());
      await send(t, 0, 1, 10);
      await scroll(t);
      await send(t, 1, 11, 4);
      await send(t, 0, 1, 10);
      expect(cursors, [null, 10]);
      await send(t, 0, 0, 10);
      expect(cursors, [null, 10, 9]);
      expect(streams[1].hasListener, isFalse);
      await send(t, 2, 10, 5);
      await t.pumpWidget(build('next'));
      expect(streams[0].hasListener || streams[2].hasListener, isFalse);
      expect(find.textContaining('Order '), findsNothing);
    },
  );
  testWidgets(
    'Cached partial results and pending responses never trigger extra queries',
    (t) async {
      await t.pumpWidget(build());
      await send(t, 0, 1, 10, confirmed: false);
      await scroll(t);
      expect(cursors, [null]);
      await send(t, 0, 1, 10);
      await scroll(t);
      expect(cursors, [null, 10]);
    },
  );
  testWidgets('Failed load retries and returns empty state', (t) async {
    await t.pumpWidget(build());
    streams.first.addError(StateError('failed'));
    await t.pump();
    await t.pump();
    await t.tap(find.textContaining('Retry'));
    await t.pump();
    await send(t, 1, 1, 0);
    expect(find.textContaining('do not have'), findsOneWidget);
    expect(cursors, [null, null]);
  });
}
