import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/services/product_sharing_service.dart';
import 'package:shopfinder/app/data/services/product_deep_link_service.dart';

void main() {
  test('a product share has a stable HTTPS link', () {
    final link = ProductSharingService.linkFor('PROD123_4');
    expect(link.toString(), 'https://shopapp-cf253.web.app/product/PROD123_4');
    expect(ProductDeepLinkService.productIdFromUri(link), 'PROD123_4');
  });

  test('the explicit Open in App scheme resolves the same product', () {
    expect(ProductDeepLinkService.productIdFromUri(
      Uri.parse('shopfinder://product/PROD123_4'),
    ), 'PROD123_4');
  });

  test('arbitrary hosts, additional path segments and injection are rejected', () {
    for (final link in [
      'https://other.example/product/PROD123',
      'http://shopapp-cf253.web.app/product/PROD123',
      'https://shopapp-cf253.web.app/register?ref_code=ABC',
      'https://shopapp-cf253.web.app/product/PROD123/extra',
      'https://shopapp-cf253.web.app/product/%3Cscript%3E',
    ]) {
      expect(ProductDeepLinkService.productIdFromUri(Uri.parse(link)), isNull);
    }
    expect(() => ProductSharingService.linkFor('../bad'), throwsArgumentError);
  });
}
