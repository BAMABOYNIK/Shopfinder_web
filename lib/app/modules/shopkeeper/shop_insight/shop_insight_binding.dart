import 'package:get/get.dart';

import 'shop_insight_controller.dart';

class ShopInsightBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ShopInsightController>(() => ShopInsightController());
  }
}
