import 'package:get/get.dart';

import 'category_products_full_controller.dart';

class CategoryProductsFullBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategoryProductsFullController>(
      () => CategoryProductsFullController(),
    );
  }
}
