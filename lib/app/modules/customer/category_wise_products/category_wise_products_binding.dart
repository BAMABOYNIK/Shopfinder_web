import 'package:get/get.dart';

import 'category_wise_products_controller.dart';

class CategoryWiseProductsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategoryWiseProductsController>(
      () => CategoryWiseProductsController(),
      fenix: true,
    );
  }
}
