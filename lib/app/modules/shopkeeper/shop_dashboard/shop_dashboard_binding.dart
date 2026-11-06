// lib/modules/shopkeeper/dashboard/shop_dashboard_binding.dart
import 'package:get/get.dart';

import 'shop_dashboard_controller.dart';

class ShopDashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ShopDashboardController());
  }
}
