// lib/modules/shopkeeper/add_product/add_product_binding.dart
import 'package:get/get.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_list/product_list_controller.dart';

class ProductListBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ProductListController());
  }
}
