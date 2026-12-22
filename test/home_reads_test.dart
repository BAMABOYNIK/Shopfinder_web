import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/home_reads.dart';

void main() {
  test(
    'Preview expiry is lazy and validation does not extend the three minutes',
    () async {
      var now = DateTime.utc(2026);
      final cache = HomeReads<String, int>(
        60,
        ttl: HomeReads.previewLifetime,
        clock: () => now,
      );
      int calls = 0;
      Future<int> read() =>
          cache.read('s', () async => ++calls, validate: (v) async => v);
      expect(await read(), 1);
      now = now.add(const Duration(seconds: 179));
      expect(await read(), 1);
      now = now.add(const Duration(seconds: 1));
      expect(calls, 1);
      expect(await read(), 2);
    },
  );
  test('Preview cache evicts oldest entry after 60 shops', () async {
    final cache = HomeReads<int, int>(60, ttl: HomeReads.previewLifetime);
    int calls = 0;
    Future<int> read(int id) => cache.read(id, () async => ++calls);
    for (int i = 0; i < 61; i++) {
      await read(i);
    }
    expect(await read(60), 61);
    expect(await read(0), 62);
  });
  test(
    'Area and national reads stay distinct and repeated area reads expire',
    () async {
      var now = DateTime.utc(2026);
      final cache = HomeReads<(double?, double?), int>(
        2,
        ttl: HomeReads.shopLifetime,
        clock: () => now,
      );
      int calls = 0;
      Future<int> fetch() async => ++calls;
      expect(await cache.read((20.0, 80.0), fetch), 1);
      expect(await cache.read((null, null), fetch), 2);
      expect(await cache.read((20.0, 80.0), fetch), 1);
      expect(await cache.read((20.1, 80.0), fetch), 3);
      now = now.add(const Duration(seconds: 299));
      expect(await cache.read((20.1, 80.0), fetch), 3);
      now = now.add(const Duration(seconds: 1));
      expect(await cache.read((20.1, 80.0), fetch), 4);
    },
  );
  test(
    'One request in flight, manual refresh cannot be overwritten by slow results',
    () async {
      final cache = HomeReads<String, int>(2, ttl: HomeReads.shopLifetime);
      final first = Completer<int>();
      final a = cache.read('x', () => first.future);
      expect(identical(a, cache.read('x', () async => 99)), isTrue);
      cache.clear();
      expect(await cache.read('x', () async => 2), 2);
      first.complete(1);
      await a;
      expect(await cache.read('x', () async => 3), 2);
    },
  );
  test('Transient errors do not block retries', () async {
    final cache = HomeReads<String, int>(2, ttl: HomeReads.shopLifetime);
    await expectLater(
      cache.read('x', () async => throw StateError('offline')),
      throwsStateError,
    );
    expect(await cache.read('x', () async => 3), 3);
  });
  test(
    'Cached preview still checks eligibility, invalidation refetches',
    () async {
      final cache = HomeReads<String, int>(1, ttl: HomeReads.previewLifetime);
      int fetches = 0, checks = 0;
      bool eligible = true;
      Future<int> load() => cache.read(
        'shop',
        () async => ++fetches,
        validate: (v) async {
          checks++;
          return eligible ? v : 0;
        },
        keep: (v) => v != 0,
      );
      expect(await load(), 1);
      expect(await load(), 1);
      expect(checks, 1);
      eligible = false;
      expect(await load(), 0);
      expect(checks, 2);
      eligible = true;
      expect(await load(), 2);
    },
  );
  test(
    'Filter each time for selected categories, deleted shops and exact expiry',
    () {
      final now = DateTime.utc(2026);
      ShopModel shop(String id, {bool deleted = false}) => ShopModel(
        shopId: id,
        shopCategories: [
          {'categoryId': ' $id '},
        ],
        isDeleted: deleted,
        activePackageId: 'paid',
        packageStatus: 'active',
        packageExpiryDate: now.add(const Duration(seconds: 1)),
      );
      final list = [shop('a'), shop('b'), shop('c', deleted: true)];
      expect(homeCategoryMatches(list, ['a'], now).single.shopId, 'a');
      expect(homeCategoryMatches(list, ['b', 'a'], now).length, 2);
      expect(homeCategoryMatches(list, [], now).length, 2);
      expect(
        homeCategoryMatches(list, [], now.add(const Duration(seconds: 1))),
        isEmpty,
      );
    },
  );
  testWidgets('Rebuild retains count listener and account changes reset it', (
    t,
  ) async {
    final auth = StreamController<String?>();
    final streams = <StreamController<int>>[];
    Widget page() => MaterialApp(
      home: HomeUnread(
        initial: 'a',
        accounts: () => auth.stream,
        watch: (uid) {
          final c = StreamController<int>();
          streams.add(c);
          return c.stream;
        },
        builder: (_, s) => Text('Count ${s.data}'),
      ),
    );
    await t.pumpWidget(page());
    streams.single.add(5);
    await t.pump();
    await t.pump();
    expect(find.text('Count 5'), findsOneWidget);
    await t.pumpWidget(page());
    auth.add('a');
    await t.pumpAndSettle();
    expect(streams.length, 1);
    auth.add('b');
    await t.pump();
    await t.pumpAndSettle();
    expect(streams.length, 2);
    expect(streams.first.hasListener, isFalse);
    expect(find.text('Count 0'), findsOneWidget);
    streams.last.add(2);
    await t.pump();
    await t.pumpAndSettle();
    expect(find.text('Count 2'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    expect(auth.hasListener, isFalse);
    expect(streams.last.hasListener, isFalse);
    unawaited(auth.close());
    for (final s in streams) {
      unawaited(s.close());
    }
  });
}
