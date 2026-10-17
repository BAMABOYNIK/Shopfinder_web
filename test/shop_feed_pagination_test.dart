import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/shop_feed_pagination.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/shop_feed_fallback.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';

void main() {
  test('first page contains up to 20 shops', () {
    final shops = List<int>.generate(53, (i) => i + 1);
    expect(ShopFeedPagination.visible(shops, 20), shops.take(20));
  });

  test('loading more reveals 40, then all 53, without duplicates', () {
    final shops = List<int>.generate(53, (i) => i + 1);
    expect(ShopFeedPagination.visible(shops, 40), shops.take(40));
    expect(ShopFeedPagination.visible(shops, 60), shops);
    expect(ShopFeedPagination.visible(shops, 80), shops);
  });

  test('national fallback paginates all national shops, not other shops', () {
    final all = [
      ...List.generate(52, (i) => ShopModel.fromMap({
        'shopId': 'national-$i', 'shopLevel': 'national',
      })),
      ShopModel.fromMap({'shopId': 'other', 'shopLevel': 'city'}),
    ];
    final matches = ShopFeedFallback.nationalOrNearestShops(
      all,
      (s) => s.shopId == 'other'
          ? 51.0
          : 100.0 + int.parse(s.shopId.split('-').last),
    );
    expect(matches.length, 52);
    expect(ShopFeedPagination.visible(matches, 20).length, 20);
    expect(ShopFeedPagination.visible(matches, 40).length, 40);
    expect(ShopFeedPagination.visible(matches, 60).length, 52);
    expect(matches.where((shop) => shop.shopId == 'other'), isEmpty);
  });

  test('nearest fallback paginates all eligible shops after first 20', () {
    final all = List.generate(45, (i) => ShopModel.fromMap({
      'shopId': 'near-$i', 'shopLevel': 'regional',
    }));
    final matches = ShopFeedFallback.nationalOrNearestShops(
      all.reversed,
      (shop) => 51.0 + int.parse(shop.shopId.split('-').last),
    );
    expect(matches.length, 45);
    expect(ShopFeedPagination.visible(matches, 20).last.shopId, 'near-19');
    expect(ShopFeedPagination.visible(matches, 40).last.shopId, 'near-39');
    expect(ShopFeedPagination.visible(matches, 60).last.shopId, 'near-44');
  });

  test('short or empty lists never need an extra page', () {
    expect(ShopFeedPagination.visible([1, 2, 3], 20), [1, 2, 3]);
    expect(ShopFeedPagination.visible(<int>[], 20), isEmpty);
    expect(ShopFeedPagination.visible([1, 2, 3], 0), isEmpty);
  });
}
