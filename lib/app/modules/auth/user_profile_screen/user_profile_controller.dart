import 'package:get/get.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/user_model.dart';
import '../../../data/services/user_global.dart';

class UserProfileController extends GetxController {
  // Reactive user model (we'll sync from UserGlobal)
  final Rx<UserModel?> user = Rx<UserModel?>(null);

  @override
  void onInit() {
    super.onInit();
    _loadUserData();
  }

  void _loadUserData() {
    user.value = UserGlobal.instance.currentUser;

    // Optional: Listen to UserGlobal changes (if using reactive version)
    // UserGlobal.instance.currentUserRx.listen((updatedUser) {
    //   user.value = updatedUser;
    // });
  }

  // Call this after returning from edit screen (optional)
  void refreshProfile() {
    user.value = UserGlobal.instance.currentUser;
    update(); // triggers GetBuilder rebuild
  }

  // Navigate to edit screen
  void goToEditProfile() {
    Get.toNamed(AppRoutes.updateUserProfile)?.then((_) {
      // Refresh when coming back
      refreshProfile();
    });
  }
}
