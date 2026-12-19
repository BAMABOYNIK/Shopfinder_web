// lib/modules/shopkeeper/shop_timing/shop_timing_binding.dart
import 'package:get/get.dart';

import 'shop_timing_controller.dart';

class ShopTimingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ShopTimingController());
  }
}
