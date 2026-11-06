import 'package:get/get.dart';
import 'product_enquiries_controller.dart';

class ProductEnquiriesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProductEnquiriesController>(() => ProductEnquiriesController());
  }
}
