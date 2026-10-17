// lib/modules/shopkeeper/create_shop/create_shop_binding.dart
import 'package:get/get.dart';

import 'create_shop_controller.dart';

class CreateShopBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => CreateShopController());
  }
}
