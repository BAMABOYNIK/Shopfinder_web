import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/modules/shopkeeper/shop_dashboard/dashboard_feed.dart';

void main() {
  late DashboardFeed<String> feed;
  late List<StreamController<String?>> sources;
  late List<String?> shops;
  late List<String> loads;
  late List<Object> errors;
  Completer<void>? wait;
  setUp(() {
    sources = [];
    shops = [];
    loads = [];
    errors = [];
    wait = null;
    feed = DashboardFeed<String>(
      subscribe: (id) {
        final s = StreamController<String?>(sync: true);
        sources.add(s);
        return s.stream;
      },
      apply: shops.add,
      products: (id) async {
        loads.add(id);
        await wait?.future;
      },
      failed: errors.add,
    );
  });
  tearDown(() {
    feed.dispose();
    for (final s in sources) {
      s.close();
    }
  });
  test(
    'Opening and metadata updates share one listener and one initial query',
    () async {
      feed.watch('a');
      feed.watch('a');
      expect(sources.length, 1);
      sources.single.add('initial');
      await feed.settled;
      sources.single.add('banner');
      feed.watch('a');
      sources.single.add('insight');
      expect(shops, ['initial', 'banner', 'insight']);
      expect(loads, ['a']);
      expect(sources.length, 1);
    },
  );
  test('Overlapping refreshes share work, later refresh is fresh', () async {
    wait = Completer();
    feed.watch('a');
    sources.single.add('initial');
    final one = feed.refresh('a');
    final two = feed.refresh('a');
    expect(identical(one, two), isTrue);
    wait!.complete();
    await one;
    await feed.refresh('a');
    expect(loads, ['a', 'a']);
  });
  test('Switch and disposal cancel old listeners', () async {
    feed.watch('a');
    sources.first.add('first');
    feed.watch('b');
    expect(sources.first.hasListener, isFalse);
    expect(shops.last, isNull);
    sources.last.add('second');
    feed.dispose();
    sources.last.add('late');
    expect(shops.last, 'second');
    expect(sources.last.hasListener, isFalse);
    expect(feed.active('b'), isFalse);
    expect(loads, ['a', 'b']);
  });
  test('Missing shop loads no products until it exists', () async {
    feed.watch('a');
    sources.single.add(null);
    await feed.refresh('a');
    expect(loads, isEmpty);
    sources.single.add('shop');
    await feed.settled;
    sources.single.add(null);
    expect(feed.active('a'), isFalse);
    sources.single.add('again');
    expect(loads, ['a', 'a']);
  });
  test('Listener errors allow retry', () async {
    feed.watch('a');
    sources.single.addError(StateError('failed'));
    await feed.refresh('a');
    sources.last.add('retried');
    expect(errors.length, 1);
    expect(sources.length, 2);
    expect(loads, ['a']);
  });
  test('Failed query can be retried without resubscribing', () async {
    wait = Completer();
    feed.watch('a');
    sources.single.add('initial');
    wait!.completeError(StateError('query'));
    await feed.settled;
    wait = null;
    await feed.refresh('a');
    expect(errors.length, 1);
    expect(loads.length, 2);
    expect(sources.length, 1);
  });
}
