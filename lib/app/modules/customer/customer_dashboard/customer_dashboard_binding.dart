import 'package:get/get.dart';

import 'customer_dashboard_controller.dart';

class CustomerDashboardBinding extends Bindings {
  @override
  void dependencies() {
    // Keep the already-loaded dashboard state for the current app session.
    // Unlike `fenix: true`, `permanent: true` does not recreate the controller
    // every time the dashboard route is opened again.
    if (!Get.isRegistered<CustomerDashboardController>()) {
      Get.put<CustomerDashboardController>(
        CustomerDashboardController(),
        permanent: true,
      );
    }
  }
}
