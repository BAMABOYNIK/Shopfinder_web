import 'package:get/get.dart';
import 'product_enquiry_analytics_controller.dart';

class ProductEnquiryAnalyticsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProductEnquiryAnalyticsController>(() => ProductEnquiryAnalyticsController());
  }
}
