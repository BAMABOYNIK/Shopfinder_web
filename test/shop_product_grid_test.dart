import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/widgets/shop_product_grid.dart';

void main() {
  testWidgets(
    'Autoload only when the sixth then sixteenth card reaches the viewport',
    (tester) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      int calls = 0;
      int count = 10;
      bool enabled = true;
      late StateSetter update;
      // Width 324 gives two cards of height 200, with a 12 pixel gap.
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 324,
              height: 400,
              child: StatefulBuilder(
                builder: (context, rebuild) {
                  update = rebuild;
                  return CustomScrollView(
                    controller: scroll,
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: 500)),
                      SliverMainAxisGroup(
                        slivers: [
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 100),
                          ),
                          ShopProductGrid(
                            count: count,
                            onNext: enabled
                                ? () async {
                                    calls++;
                                  }
                                : null,
                            buildProduct: (context, i) => Text('Item $i'),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 44)),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 0);
      Future<void> jump(double position) async {
        scroll.jumpTo(position);
        await tester.pumpAndSettle();
      }

      await jump(820);
      expect(calls, 0);
      await jump(825);
      expect(calls, 1);
      await jump(940);
      await jump(830);
      await tester.pump(const Duration(seconds: 3));
      expect(calls, 1);
      update(() {
        count = 20;
      });
      await tester.pumpAndSettle();
      await jump(1880);
      expect(calls, 1);
      await jump(1885);
      expect(calls, 2);
      update(() {
        enabled = false;
      });
      await tester.pumpAndSettle();
      await jump(200);
      await jump(scroll.position.maxScrollExtent);
      expect(calls, 2);
    },
  );
}
