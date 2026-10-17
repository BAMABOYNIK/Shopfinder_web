import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';

void main() {
  group('ShopModel Insights', () {
    test('limits visible Insight images using active package limit', () {
      final shop = ShopModel.fromMap({
        'shopId': 'shop-1',
        'insightImages': ['one', 'two', 'three'],
        'categoryLimits': {'Insight': 2},
      });

      expect(shop.insightPhotoLimit, 2);
      expect(shop.visibleInsightImages, ['one', 'two']);
    });

    test('zero or missing Insight allowance publishes no Insight images', () {
      final zero = ShopModel.fromMap({
        'shopId': 'shop-1',
        'insightImages': ['one'],
        'categoryLimits': {'Insight': 0},
      });
      final missing = ShopModel.fromMap({
        'shopId': 'shop-2',
        'insightImages': ['one'],
        'categoryLimits': {'All': 10},
      });

      expect(zero.visibleInsightImages, isEmpty);
      expect(missing.visibleInsightImages, isEmpty);
    });

    test('accepts compatible Insight limitation aliases', () {
      final shop = ShopModel.fromMap({
        'shopId': 'shop-1',
        'insightImages': ['one', 'two'],
        'categoryLimits': {'insightPhotos': '1'},
      });

      expect(shop.insightPhotoLimit, 1);
      expect(shop.visibleInsightImages, ['one']);
    });
  });
}
