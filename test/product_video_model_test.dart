import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/product_model.dart';

void main() {
  test('normal products have no Preview badge', () {
    final product = ProductModel.fromMap({
      'productId': 'one', 'shopId': 's', 'productName': 'No video',
    });
    expect(product.hasVideo, isFalse);
  });

  test('products with published videos offer Preview', () {
    final product = ProductModel.fromMap({
      'productId': 'two', 'shopId': 's', 'videoUrl': 'https://example.org/demo.mp4',
      'videoDuration': 19.5,
    });
    expect(product.hasVideo, isTrue);
    expect(product.videoDuration, 19.5);
    // Only the Cloud Function may modify video data; client toMap is safe.
    expect(product.toMap().containsKey('videoUrl'), isFalse);
    expect(product.toMap().containsKey('videoDuration'), isFalse);
  });
}
