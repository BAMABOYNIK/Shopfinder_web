import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/data/models/shop_category_request.dart';

void main() {
  test('equivalent suggestions share a Firestore-safe official ID', () {
    final first = ShopCategoryRequest.officialId('  Watch  /  Repair ');
    expect(first, ShopCategoryRequest.officialId('watch / repair'));
    expect(first, isNot(contains('/')));
  });

  test('assignment retains other categories and resolves earlier product IDs', () {
    final target = {'categoryId': 'A', 'categoryName': 'Repair'};
    final other = {'categoryId': 'B', 'categoryName': 'Hardware'};
    final result = ShopCategoryRequest.assign([
      target, other, {'categoryId': 'LOCAL_S1', 'categoryName': 'Watch servicing'},
    ], 'S1', target);
    expect(result, hasLength(2));
    expect(result.first, other);
    expect(ShopCategoryRequest.matches(result.last, 'A'), isTrue);
    expect(ShopCategoryRequest.matches(result.last, 'LOCAL_S1'), isTrue);
    expect(ShopCategoryRequest.matches(result.last, 'LOCAL_S2'), isFalse);
  });
}
