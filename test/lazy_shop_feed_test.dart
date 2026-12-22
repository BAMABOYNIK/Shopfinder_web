import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/lazy_shop_feed.dart';

void main() {
  testWidgets('100 shops build near the viewport and discard distant rows', (
    t,
  ) async {
    final built = <String>{};
    final shops = List.generate(100, (i) => ShopModel(shopId: 's$i'));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LazyShopFeed(
            shops: shops,
            header: const Text('Header'),
            footer: const Text('More shops'),
            card: (shop) {
              built.add(shop.shopId);
              return SizedBox(
                height: 220,
                child: ListView.builder(
                  key: PageStorageKey<String>('products-${shop.shopId}'),
                  scrollDirection: Axis.horizontal,
                  itemExtent: 100,
                  itemCount: 30,
                  itemBuilder: (_, i) => Text('${shop.shopId} product $i'),
                ),
              );
            },
          ),
        ),
      ),
    );
    expect(built.length, lessThan(10));
    expect(built, contains('s0'));
    expect(find.text('More shops'), findsNothing);
    final horizontal = find.byKey(const PageStorageKey<String>('products-s0'));
    await t.drag(horizontal, const Offset(-600, 0));
    await t.pumpAndSettle();
    final offset = t
        .state<ScrollableState>(
          find.descendant(of: horizontal, matching: find.byType(Scrollable)),
        )
        .position
        .pixels;
    expect(offset, greaterThan(0));
    final scroll = t
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    scroll.jumpTo(4000);
    await t.pumpAndSettle();
    expect(horizontal, findsNothing);
    // Count mounted rows, including the offscreen buffer. A long jump may
    // briefly lay out intervening variable-height rows.
    expect(
      find.byType(ListView, skipOffstage: false).evaluate().length - 1,
      inInclusiveRange(1, 9),
    );
    expect(built, isNot(contains("s99")));
    scroll.jumpTo(0);
    await t.pumpAndSettle();
    expect(
      t
          .state<ScrollableState>(
            find.descendant(of: horizontal, matching: find.byType(Scrollable)),
          )
          .position
          .pixels,
      closeTo(offset, 1),
    );
  });
  testWidgets('Header and footer survive empty and filtered feeds', (t) async {
    Widget feed(int n) => MaterialApp(
      home: Scaffold(
        body: LazyShopFeed(
          shops: List.generate(n, (i) => ShopModel(shopId: 's$i')),
          header: const Text('Categories'),
          footer: const Text('Footer'),
          card: (s) => SizedBox(height: 100, child: Text(s.shopId)),
        ),
      ),
    );
    await t.pumpWidget(feed(0));
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Footer'), findsOneWidget);
    await t.pumpWidget(feed(3));
    expect(find.text('s2'), findsOneWidget);
    await t.pumpWidget(feed(1));
    expect(find.text('s2'), findsNothing);
    expect(find.text('Footer'), findsOneWidget);
  });
}
