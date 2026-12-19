// lib/modules/shopkeeper/add_product/add_product_binding.dart
import 'package:get/get.dart';

import 'add_product_controller.dart';

class AddProductBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(
      AddProductController(),
      permanent: false,
    ); // Will be deleted when screen pops
  }
}
