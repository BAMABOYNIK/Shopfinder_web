import 'package:get/get.dart';

import 'customers_shop_details_controller.dart';

class CustomersShopDetailsBinding extends Bindings {
  @override
  void dependencies() {
    final args = Get.arguments;
    final tag = args is Map ? args['qrTag'] as String? : null;
    Get.lazyPut<CustomersShopDetailsController>(
      () => CustomersShopDetailsController(),
      tag: tag,
      fenix: tag == null,
    );
  }
}
