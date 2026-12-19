// lib/app/modules/product_details/customer_product_details_binding.dart
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CustomerProductDetailsController>(
      () => CustomerProductDetailsController(
        // Get.arguments should contain the ProductModel
        product: Get.arguments as ProductModel,
      ),
    );
  }
}
