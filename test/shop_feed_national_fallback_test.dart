import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/shop_feed_fallback.dart';

void main() {
  ShopModel shop(String id, {String? level, String? packageId}) =>
      ShopModel.fromMap({
        'shopId': id,
        if (level != null) 'shopLevel': level,
        // Package metadata must not affect national fallback classification.
        if (packageId != null) 'activePackageId': packageId,
        'packageStatus': 'expired',
      });

  test('50 km boundary counts as local, but beyond 50 does not', () {
    final local = shop('local');
    final distant = shop('distant');
    final distances = {'local': 50.0, 'distant': 52.0};

    expect(
      ShopFeedFallback.hasShopWithin50Km(
        [local, distant],
        (s) => distances[s.shopId]!,
      ),
      isTrue,
    );
    expect(
      ShopFeedFallback.hasShopWithin50Km(
        [distant],
        (s) => distances[s.shopId]!,
      ),
      isFalse,
    );
  });

  test('one shop at 50 km keeps the normal radius-first feed', () {
    final candidates = [
      shop('outside', level: 'national'),
      shop('in-radius', level: 'local'),
      shop('nearby', level: 'city'),
      shop('farthest', level: 'regional'),
    ];
    final distances = <String, double>{
      'outside': 200, 'in-radius': 20, 'nearby': 50, 'farthest': 600,
    };
    final result = ShopFeedFallback.selectShops(
      shops: candidates,
      distanceKmFor: (s) => distances[s.shopId]!,
      hasCustomerLocation: true,
      // Customer chose a 25 km radius; the fixed 50 km check is independent.
      isWithinSelectedRadius: (s) => distances[s.shopId]! <= 25,
    );
    expect(
      result.map((s) => s.shopId),
      ['in-radius', 'nearby', 'outside', 'farthest'],
    );
  });

  test('no shop within 50 km triggers national-only list', () {
    final candidates = [
      shop('local-closest', level: 'local'),
      shop('national-far', level: ' NATIONAL '),
      shop('national-near', level: 'national'),
    ];
    final distances = <String, double>{
      'local-closest': 51, 'national-far': 300, 'national-near': 72,
    };
    final result = ShopFeedFallback.selectShops(
      shops: candidates,
      distanceKmFor: (s) => distances[s.shopId]!,
      hasCustomerLocation: true,
      isWithinSelectedRadius: (_) => false,
    );
    expect(result.map((s) => s.shopId), ['national-near', 'national-far']);
  });

  test('no local or national shops shows all nearest regardless of level', () {
    final candidates = [
      shop('distant', level: 'regional'),
      shop('closest', level: 'local'),
      shop('middle'),
    ];
    final distances = <String, double>{
      'distant': 300, 'closest': 51, 'middle': 80,
    };
    final result = ShopFeedFallback.selectShops(
      shops: candidates,
      distanceKmFor: (s) => distances[s.shopId]!,
      hasCustomerLocation: true,
      isWithinSelectedRadius: (_) => false,
    );
    expect(result.map((s) => s.shopId), ['closest', 'middle', 'distant']);
  });

  test('unavailable location does not force national fallback', () {
    final candidates = [
      shop('ordinary', level: 'local'),
      shop('national', level: 'national'),
    ];
    final result = ShopFeedFallback.selectShops(
      shops: candidates,
      distanceKmFor: (_) => double.infinity,
      hasCustomerLocation: false,
      isWithinSelectedRadius: (_) => false,
    );
    expect(result.map((s) => s.shopId), unorderedEquals(['ordinary', 'national']));
  });

  test('duplicate IDs are never listed twice in normal flow', () {
    final candidates = [
      shop('near'), shop('far'), shop('near'), shop('far'),
    ];
    final result = ShopFeedFallback.selectShops(
      shops: candidates,
      distanceKmFor: (s) => s.shopId == 'near' ? 2 : 100,
      hasCustomerLocation: true,
      isWithinSelectedRadius: (s) => s.shopId == 'near',
    );
    expect(result.map((s) => s.shopId), ['near', 'far']);
  });

  test('missing shop coordinates cannot count as a nearby shop', () {
    expect(
      ShopFeedFallback.hasShopWithin50Km(
        [shop('unknown')],
        (_) => double.infinity,
      ),
      isFalse,
    );
  });

  test('shopLevel is read from the shop document and round trips', () {
    final national = shop('id', level: 'national');
    expect(national.shopLevel, 'national');
    expect(national.isNationalShop, isTrue);
    expect(national.toMap()['shopLevel'], 'national');
    expect(shop('missing').toMap().containsKey('shopLevel'), isFalse);
  });

  test('national shops are selected only by their own shopLevel', () {
    final candidates = [
      shop('basic', level: 'local', packageId: 'premium'),
      shop('not-set', packageId: 'premium'),
      shop('national-b', level: 'national'),
      shop('national-a', level: ' NATIONAL '),
      shop('other', level: 'regional'),
    ];
    final distances = <String, double>{
      'basic': 70, 'not-set': 80, 'national-b': 300,
      'national-a': 60, 'other': 100,
    };
    final result = ShopFeedFallback.nationalShops(
      candidates,
      (s) => distances[s.shopId]!,
    );
    expect(result.map((s) => s.shopId), ['national-a', 'national-b']);
  });

  test('national shops win even if other shops are closer', () {
    final candidates = [
      shop('basic-close', level: 'local', packageId: 'premium'),
      shop('national-far', level: 'national'),
    ];
    final distances = {'basic-close': 55.0, 'national-far': 200.0};
    final result = ShopFeedFallback.nationalOrNearestShops(
      candidates,
      (s) => distances[s.shopId]!,
    );
    expect(result.map((s) => s.shopId), ['national-far']);
  });

  test('no national shops falls back to closest shops of any level', () {
    final candidates = [
      shop('far', level: 'local'),
      shop('closest', level: 'city'),
      shop('middle', level: 'regional'),
    ];
    final distances = {'far': 150.0, 'closest': 58.0, 'middle': 90.0};
    final result = ShopFeedFallback.nationalOrNearestShops(
      candidates,
      (s) => distances[s.shopId]!,
    );
    expect(result.map((s) => s.shopId), ['closest', 'middle', 'far']);
  });

  test('nearest fallback returns all shops, deduplicated and sorted', () {
    final candidates = [
      for (var i = 12; i >= 1; i--) shop('shop-$i', level: 'local'),
      shop('shop-1', level: 'local'),
    ];
    final result = ShopFeedFallback.nationalOrNearestShops(
      candidates,
      (s) => double.parse(s.shopId.split('-').last) + 50,
    );
    expect(
      result.map((s) => s.shopId),
      [for (var i = 1; i <= 12; i++) 'shop-$i'],
    );
  });

  test('duplicate national shops appear only once', () {
    final result = ShopFeedFallback.nationalOrNearestShops(
      [shop('n', level: 'national'), shop('n', level: 'national')],
      (_) => 90.0,
    );
    expect(result.map((s) => s.shopId), ['n']);
  });

  test('no eligible shops shows no shop cards', () {
    final result = ShopFeedFallback.nationalOrNearestShops(
      <ShopModel>[],
      (_) => 55.0,
    );
    expect(result, isEmpty);
  });
}
