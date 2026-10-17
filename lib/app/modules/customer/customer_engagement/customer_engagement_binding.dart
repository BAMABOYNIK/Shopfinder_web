import 'package:get/get.dart';
import 'customer_engagement_controller.dart';

class CustomerEngagementBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(CustomerEngagementController.new);
}
