import 'package:get/get.dart';
import 'order_requests_controller.dart';

class OrderRequestsBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut<OrderRequestsController>(() => OrderRequestsController());
}
