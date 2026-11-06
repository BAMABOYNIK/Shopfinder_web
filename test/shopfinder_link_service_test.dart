import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/services/shopfinder_link_service.dart';
import 'package:shopfinder/app/data/services/product_sharing_service.dart';

void main() {
  test('canonical product URL is shared with the mobile app', () {
    expect(ProductSharingService.linkFor('SKU_123').toString(),
        'https://shopapp-cf253.web.app/product/SKU_123');
    expect(ShopFinderLinkService.productIdFromUri(Uri.parse(
        'https://shopapp-cf253.web.app/product/SKU_123')), 'SKU_123');
  });

  test('website query carries product ID to Flutter Web', () {
    expect(ShopFinderLinkService.productIdFromUri(Uri.parse(
        'https://shopfinderonline.web.app/?shared_product=SKU_123')),
        'SKU_123');
    expect(ShopFinderLinkService.productIdFromUri(Uri.parse(
        'https://shopfinderonline.web.app/product/SKU_123')),
        'SKU_123');
  });

  test('native app scheme works', () {
    expect(ShopFinderLinkService.productIdFromUri(
        Uri.parse('shopfinder://product/SKU_123')), 'SKU_123');
  });

  test('malformed IDs and untrusted hosts are not accepted', () {
    expect(ShopFinderLinkService.productIdFromUri(Uri.parse(
        'https://attacker.example/product/SKU_123')), isNull);
    expect(ShopFinderLinkService.productIdFromUri(Uri.parse(
        'https://shopapp-cf253.web.app/product/a%2Fb')), isNull);
    expect(ShopFinderLinkService.productIdFromUri(Uri.parse(
        'https://shopfinderonline.web.app/?shared_product=%3Cscript%3E')), isNull);
  });

  test('old referral parameters work automatically on web', () {
    expect(ShopFinderLinkService.referralCodeFromUri(Uri.parse(
        'https://shopapp-cf253.web.app/register?ref_code=abcd1234')),
        'ABCD1234');
    expect(ShopFinderLinkService.referralCodeFromUri(Uri.parse(
        'https://shopfinderonline.web.app/register?ref=abcd1234')),
        'ABCD1234');
    expect(ShopFinderLinkService.referralCodeFromUri(Uri.parse(
        'https://shopfinderonline.web.app/?ref_code=abcd1234')),
        'ABCD1234');
  });

  test('invalid or off-path referral links do not activate signup', () {
    expect(ShopFinderLinkService.referralCodeFromUri(Uri.parse(
        'https://evil.test/register?ref_code=ABCDEFGH')), isNull);
    expect(ShopFinderLinkService.referralCodeFromUri(Uri.parse(
        'https://shopfinderonline.web.app/product/OK?ref_code=ABCDEFGH')),
        isNull);
    expect(ShopFinderLinkService.referralCodeFromUri(Uri.parse(
        'https://shopfinderonline.web.app/register?ref=bad')), isNull);
  });
}
