import 'package:get/get.dart';

import 'customer_dashboard_controller.dart';

class CustomerDashboardBinding extends Bindings {
  @override
  void dependencies() {
   /* Get.lazyPut<CustomerDashboardController>(
      () => CustomerDashboardController(),
      fenix: true, // Keeps alive even after navigation
    );*/
    if (!Get.isRegistered<CustomerDashboardController>()) {
      Get.put<CustomerDashboardController>(
        CustomerDashboardController(),
        permanent: true,
      );
    }
  }
}
