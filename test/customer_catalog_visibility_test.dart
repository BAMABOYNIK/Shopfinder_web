import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/product_model.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';
import 'package:shopfinder/app/data/services/customer_catalog_visibility.dart';

void main() {
  final now = DateTime.utc(2026, 10, 24, 12);

  ShopModel shop(String id, {
    String? packageId = 'paid-package',
    String? status = 'active',
    DateTime? expiry,
    bool? deleted = false,
  }) => ShopModel(
        shopId: id,
        activePackageId: packageId,
        packageStatus: status,
        packageExpiryDate: expiry ?? now.add(const Duration(days: 10)),
        isDeleted: deleted,
      );

  test('active, unexpired recharge publishes products in catalogue', () {
    final products = [
      ProductModel(productId: 'a', shopId: 'recharged'),
      ProductModel(productId: 'b', shopId: 'recharged', isDeleted: true),
      ProductModel(productId: 'c', shopId: 'not-paid'),
      ProductModel(productId: 'd', shopId: 'expired'),
      ProductModel(productId: 'e', shopId: 'deleted-shop'),
      ProductModel(productId: 'f', shopId: 'missing-shop'),
      ProductModel(productId: 'g'),
    ];
    final shops = {
      'recharged': shop('recharged'),
      'not-paid': shop('not-paid', packageId: null),
      'expired': shop('expired', expiry: now.subtract(const Duration(seconds: 1))),
      'deleted-shop': shop('deleted-shop', deleted: true),
    };
    final listed = CustomerCatalogVisibility.filter(products, shops, at: now);
    expect(listed.map((product) => product.productId).toList(), ['a']);
    // Public filtering must not remove the source products (including saved IDs).
    expect(products.length, 7);
  });

  test('recharge only qualifies with package ID, active status and future expiry', () {
    final product = ProductModel(productId: 'one', shopId: 'shop');
    bool visible(ShopModel candidate) => CustomerCatalogVisibility.isVisible(
          product,
          {'shop': candidate},
          at: now,
        );

    expect(visible(shop('shop', status: 'pending')), isFalse);
    expect(visible(shop('shop', status: 'inactive')), isFalse);
    expect(visible(shop('shop', packageId: ' ')), isFalse);
    expect(visible(shop('shop', expiry: now)), isFalse);
    expect(visible(shop('shop', status: 'ACTIVE')), isTrue);
  });

  test('product becomes eligible again without recreating saved product', () {
    final product = ProductModel(productId: 'saved-id', shopId: 'shop');
    final expired = shop('shop', expiry: now.subtract(const Duration(days: 1)));
    final recharged = shop('shop', expiry: now.add(const Duration(days: 30)));
    expect(CustomerCatalogVisibility.isVisible(product, {'shop': expired}, at: now), isFalse);
    expect(CustomerCatalogVisibility.isVisible(product, {'shop': recharged}, at: now), isTrue);
    expect(product.productId, 'saved-id');
  });
}
