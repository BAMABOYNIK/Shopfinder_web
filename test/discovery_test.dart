import 'package:get/get.dart';
import 'package:shopfinder/app/data/services/firestore_service.dart';
import 'package:shopfinder/app/data/services/global_categories_service.dart';
import 'package:shopfinder/app/data/services/customer_global_location_service.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';
import 'package:shopfinder/app/data/models/product_model.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/customer_dashboard_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/discovery_helper.dart';

void main() {
  testWidgets(
    'A deep match is available without downloading the full catalogue or repeating pages',
    (t) async {
      Get.testMode = true;
      Get.put(GlobalLocationService());
      Get.put(GlobalCategoriesService());
      final db = _DiscoveryDatabase();
      final home = Get.put(CustomerDashboardController(service: db));
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      expect(db.calls, 1);
      home.searchController.text = 'ki';
      await t.pump(const Duration(milliseconds: 100));
      home.searchController.text = 'kiwi';
      await t.pump(const Duration(milliseconds: 351));
      await t.pump(const Duration(seconds: 1));
      expect(home.searchQuery.value, 'kiwi');
      expect(home.filteredShops, isEmpty);
      expect(home.canSearchMore, isTrue);
      expect(db.calls, 1);
      await home.searchMoreProducts();
      expect(db.calls, 2);
      expect(home.filteredShops.single.shopId, 'shop');
      expect(
        home
            .displayProductsForShop(home.filteredShops.single)
            .first
            .productName,
        'Kiwi',
      );
      home.clearSearch();
      expect(home.searchQuery.value, isEmpty);
      home.searchController.text = 'kiwi';
      await t.pump(const Duration(milliseconds: 351));
      expect(home.filteredShops.single.shopId, 'shop');
      expect(home.canSearchMore, isFalse);
      expect(db.calls, 2);
      Get.delete<CustomerDashboardController>(force: true);
      Get.reset();
    },
  );

  testWidgets('Typing, selection, submit, clear and disposal', (t) async {
    final seen = <String>[];
    final input = DiscoveryInput(seen.add);
    input.change('a');
    await t.pump(const Duration(milliseconds: 200));
    input.change('ap');
    await t.pump(const Duration(milliseconds: 200));
    input.change('apple');
    await t.pump(const Duration(milliseconds: 349));
    expect(seen, isEmpty);
    input.change('apple ');
    await t.pump(const Duration(milliseconds: 1));
    expect(seen, ['apple']);
    input.change('pear');
    input.change('');
    await t.pump(const Duration(seconds: 1));
    expect(seen, ['apple', '']);
    input.change('shop', submit: true);
    expect(seen.last, 'shop');
    input.change('late');
    input.dispose();
    await t.pump(const Duration(seconds: 1));
    expect(seen.last, 'shop');
  });
  test('Each round gives each shop one turn and bounds parallel work', () {
    final r = DiscoveryRound();
    final ids = List.generate(10, (i) => 's$i');
    expect(r.take(ids, 4), ids.take(4));
    expect(r.take(ids, 4), ids.skip(4).take(4));
    expect(r.take(ids, 4), ids.skip(8));
    expect(r.take(ids, 4), isEmpty);
  });
  test('Repeated ranking only scores new items and keeps highest matches', () {
    final ranking = DiscoveryRanking<int>(3);
    int calls = 0;
    double score(int v) {
      calls++;
      return v.toDouble();
    }

    expect(ranking.score('a', 'fruit', [3, 2, 1], score), 3);
    ranking.score('a', 'fruit', [3, 2, 1], score);
    expect(calls, 3);
    ranking.score('a', 'fruit', [3, 2, 1, 0, 5, 4], score);
    expect(calls, 6);
    expect(ranking.results('a', 'fruit'), [5, 4, 3]);
    ranking.invalidate('a');
    ranking.score('a', 'fruit', [2, 1], score);
    expect(ranking.results('a', 'fruit'), [2, 1]);
    ranking.score('a', 'other', [4, 3], score);
    expect(ranking.results('a', 'fruit'), isEmpty);
    ranking.reset();
    expect(ranking.results('a', 'other'), isEmpty);
  });
  test('Large feed ranks once per product across page appends', () {
    final ranking = DiscoveryRanking<int>(9);
    int calls = 0;
    for (int page = 1; page <= 5; page++) {
      for (int i = 0; i < 100; i++) {
        ranking.score('shop$i', 'match', List.generate(page * 20, (i) => i), (
          v,
        ) {
          calls++;
          return v.toDouble();
        });
      }
    }
    expect(calls, 10000);
    expect(ranking.results('shop1', 'match').first, 99);
  });
}

class _DiscoveryDatabase implements FirestoreService {
  int calls = 0;
  @override
  Future<List<ShopModel>> getShopsByCategories(
    List<String> ids, {
    double? latitude,
    double? longitude,
  }) async => [
    ShopModel(
      shopId: 'shop',
      shopName: 'Store',
      packageStatus: 'active',
      activePackageId: 'p',
      packageExpiryDate: DateTime.now().add(const Duration(days: 1)),
    ),
  ];
  @override
  Future<ProductPage> getDashboardPage(
    String shopId, {
    required int limit,
    ProductPage? after,
  }) async {
    calls++;
    return ProductPage(
      products: [
        ProductModel(
          productId: after == null ? 'a' : 'b',
          productName: after == null ? 'Tea' : 'Kiwi',
          shopId: shopId,
        ),
      ],
      lastDocument: null,
      hasMore: after == null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
