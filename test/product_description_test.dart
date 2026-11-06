import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/product_model.dart';

void main() {
  group('Product descriptions', () {
    test('reads the description already saved by the product form', () {
      final product = ProductModel.fromMap({
        'productId': 'p1',
        'productName': 'Soap',
        'generalAttributes': {
          'sellingPrice': 45,
          'description': '  Fresh\n herbal   soap ',
        },
      });
      expect(product.description, 'Fresh herbal soap');
      expect(product.toMap()['generalAttributes']['description'], '  Fresh\n herbal   soap ');
    });

    test('supports legacy top-level and category descriptions', () {
      final legacy = ProductModel.fromMap({
        'productId': 'p2',
        'description': 'Handmade item',
      });
      expect(legacy.description, 'Handmade item');

      final categoryOnly = ProductModel.fromMap({
        'productId': 'p3',
        'categorySpecificAttributes': {'productDescription': 'Cotton blend'},
      });
      expect(categoryOnly.description, 'Cotton blend');
    });

    test('missing and cleared descriptions do not display placeholders', () {
      expect(ProductModel(productId: 'empty').description, isNull);
      final product = ProductModel.fromMap({
        'productId': 'p4',
        'description': 'Old description',
        'generalAttributes': {'description': ''},
      });
      expect(product.description, isNull);
      expect(product.copyWith(generalAttributes: {'description': 'New'}).description, 'New');
    });
  });
}
