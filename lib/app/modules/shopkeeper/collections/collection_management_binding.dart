import 'package:get/get.dart';

import 'collection_management_controller.dart';

class CollectionManagementBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => CollectionManagementController());
  }
}
