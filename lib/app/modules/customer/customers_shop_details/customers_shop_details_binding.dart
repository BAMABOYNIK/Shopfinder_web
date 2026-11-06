import 'package:get/get.dart';

import 'customers_shop_details_controller.dart';

class CustomersShopDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CustomersShopDetailsController>(
      () => CustomersShopDetailsController(),
      fenix: true,
    );
  }
}
