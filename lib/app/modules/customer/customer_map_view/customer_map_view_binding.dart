import 'package:get/get.dart';

import 'customer_map_view_controller.dart';

class CustomerMapViewBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CustomerMapViewController>(
      () => CustomerMapViewController(),
      fenix: true,
    );
  }
}
