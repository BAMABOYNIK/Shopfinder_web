import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/services/announcement_service.dart';
import 'package:shopfinder/app/data/services/product_quota_service.dart';

void main() {
  test('Shop ID isolates announcements within a category', () {
    expect(shopTopic('101'), 'shop_MTAx');
    final subscriptions = audience('CUSTOMER', {'101': true, '102': false});
    expect(subscriptions, contains(shopTopic('101')));
    expect(subscriptions, isNot(contains(shopTopic('102'))));
    expect(subscriptions, isNot(contains('monomart_shopkeepers')));
  });
  test('Mute and unfollow stop the same shop topic', () {
    expect(audience('SHOPKEEPER', {'a': false}), audience('SHOPKEEPER', {}));
  });
  test('Both roles get each public audience once', () {
    expect(audience('BOTH', {}), {
      'monomart_all',
      'monomart_customers',
      'monomart_shopkeepers',
    });
  });
  test('Both soft deletion flags free a listing', () {
    for (final flag in ['isDeleted', 'is_deleted']) {
      expect(ShopProductQuota.isListedProduct({flag: true}), false);
    }
  });
}
