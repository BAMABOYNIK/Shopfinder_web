import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/product_model.dart';
import 'package:shopfinder/app/data/services/shop_catalogue.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  late List<ProductModel> rows;
  late ShopCatalogue pager;
  int read = 0, extras = 0;
  bool missing = false, fail = false;
  void prepare(int n, {Set<int> deleted = const {}}) {
    read = 0;
    extras = 0;
    fail = false;
    missing = false;
    rows = List.generate(
      n,
      (i) => ProductModel(
        productId: 'p$i',
        productName: 'Plate $i',
        categories: i == n - 1 ? ['premium', 'trending'] : [],
        collectionId: i > 40 ? 'other' : 'first',
        isDeleted: deleted.contains(i),
        generalAttributes: {'inStock': i.isEven},
      ),
    );
    pager = ShopCatalogue(
      (cursor, limit) async {
        if (fail) throw StateError('test failure');
        final start = cursor as int? ?? 0;
        final page = rows.skip(start).take(limit).toList();
        read += page.length;
        return (
          items: page,
          cursor: start + page.length,
          end: page.length < limit,
        );
      },
      () async {
        extras++;
        if (missing)
          throw FirebaseException(plugin: 'test', code: 'failed-precondition');
        return rows.where(ShopCatalogue.isFeatured).toList();
      },
      () async {
        extras++;
        final visible = rows.where((p) => p.isDeleted != true);
        return (
          total: visible.length,
          inStock: visible
              .where((p) => p.generalAttributes?['inStock'] == true)
              .length,
        );
      },
    );
  }

  test('Small and empty shops need no extra queries', () async {
    for (final n in [0, 1, 9, 10]) {
      prepare(n);
      await pager.next();
      expect(pager.more, false);
      expect(pager.items.length, n);
      expect(extras, 0);
    }
  });
  test(
    '600 items, 10 visible, lookahead reused and older highlights available',
    () async {
      prepare(600);
      await Future.wait([pager.next(), pager.next()]);
      expect(read, 11);
      expect(pager.items.length, 10);
      expect(pager.summary!.total, 600);
      expect(pager.summary!.inStock, 300);
      expect(pager.featured.single.productId, 'p599');
      await pager.next();
      expect(read, 21);
      expect(pager.items.length, 20);
      while (pager.more) {
        await pager.next(scanning: true);
      }
      expect(pager.items.where((p) => p.productName == 'Plate 599').length, 1);
      expect(pager.items.where((p) => p.collectionId == 'other').length, 559);
      expect(pager.items.map((p) => p.productId).toSet().length, 600);
      expect(read, 600);
      expect(extras, 2);
    },
  );
  test('Deleted rows and ties do not replace a visible product', () async {
    prepare(45, deleted: {0, 1, 20, 44});
    await pager.next();
    expect(pager.items.length, 10);
    expect(pager.summary!.total, 41);
    expect(pager.featured, isEmpty);
    while (pager.more) {
      await pager.next();
    }
    expect(pager.items, rows.where((p) => p.isDeleted != true));
  });
  test('Retry after a failed page resumes from the previous cursor', () async {
    prepare(21);
    await pager.next();
    fail = true;
    await expectLater(pager.next(), throwsStateError);
    expect(pager.items.length, 10);
    fail = false;
    await pager.next();
    expect(pager.items.length, 20);
    await pager.next();
    expect(pager.items, rows);
  });
  test('Missing index can finish using the original cursor', () async {
    prepare(125);
    missing = true;
    await pager.next();
    expect(pager.needsFullScan, true);
    while (pager.needsFullScan) {
      await pager.next(scanning: true);
    }
    expect(pager.featured.single.productId, 'p124');
    expect(read, 125);
  });
  test(
    'Leaving the screen stops further reads and drops late results',
    () async {
      prepare(600);
      final pending = pager.next();
      pager.cancelled = true;
      await pending;
      expect(pager.items, isEmpty);
      expect(extras, 0);
    },
  );
}
