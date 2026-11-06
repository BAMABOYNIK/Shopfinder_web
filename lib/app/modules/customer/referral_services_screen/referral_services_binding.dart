import 'package:get/get.dart';

import 'referral_services_controller.dart';

class ReferralServicesBinding implements Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ReferralServicesController>(() => ReferralServicesController());
  }
}
