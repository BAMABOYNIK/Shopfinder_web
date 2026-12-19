// lib/modules/shopkeeper/shop_gallery/shop_gallery_binding.dart
import 'package:get/get.dart';

import 'shop_gallery_controller.dart';

class ShopGalleryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ShopGalleryController());
  }
}
