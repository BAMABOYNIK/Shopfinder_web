// Binding
import 'package:get/get.dart';
import 'package:shopfinder/app/modules/customer/view_products_screen/view_products_controller.dart';

class ViewProductsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ViewProductsController>(() => ViewProductsController());
  }
}
