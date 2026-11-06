// lib/modules/shopkeeper/shop_location/shop_location_binding.dart
import 'package:get/get.dart';

import 'shop_location_controller.dart';

class ShopLocationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ShopLocationController());
  }
}
