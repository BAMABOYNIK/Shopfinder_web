// lib/app/modules/auth/user_profile_screen/user_profile_binding.dart
import 'package:get/get.dart';

import 'user_profile_controller.dart';

class UserProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => UserProfileController());
  }
}
