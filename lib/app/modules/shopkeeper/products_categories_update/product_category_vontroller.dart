import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';

class ShopProductController extends GetxController {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// 🔄 Loading states
  var isAssigning = false.obs;
  var isRemoving = false.obs;
  var isDeleting = false.obs;

  /// ✅ ASSIGN CATEGORY
  Future<void> assignCategory({
    required String shopId,
    required String productId,
    required String categoryName,
  }) async {
    try {
      isAssigning.value = true;

      final result = await _functions
          .httpsCallable('assignCategoryToProduct')
          .call({
            "shopId": shopId,
            "productId": productId,
            "categoryName": categoryName,
          });

      Get.snackbar("Success", result.data["message"]);
    } catch (e) {
      Get.snackbar("Error", _getErrorMessage(e));
    } finally {
      isAssigning.value = false;
    }
  }

  /// ❌ REMOVE CATEGORY
  Future<void> removeCategory({
    required String shopId,
    required String productId,
    required String categoryName,
  }) async {
    try {
      isRemoving.value = true;

      await _functions.httpsCallable('removeCategoryFromProduct').call({
        "shopId": shopId,
        "productId": productId,
        "categoryName": categoryName,
      });

      Get.snackbar("Success", "Category removed");
    } catch (e) {
      Get.snackbar("Error", _getErrorMessage(e));
    } finally {
      isRemoving.value = false;
    }
  }

  /// 🗑️ DELETE PRODUCT (SOFT DELETE)
  Future<void> deleteProduct({
    required String shopId,
    required String productId,
  }) async {
    try {
      isDeleting.value = true;

      await _functions.httpsCallable('deleteProduct').call({
        "shopId": shopId,
        "productId": productId,
      });

      Get.snackbar("Success", "Product deleted");
    } catch (e) {
      Get.snackbar("Error", _getErrorMessage(e));
    } finally {
      isDeleting.value = false;
    }
  }

  /// 🧠 ERROR HANDLER (VERY IMPORTANT)
  String _getErrorMessage(dynamic e) {
    if (e is FirebaseFunctionsException) {
      switch (e.code) {
        case 'invalid-argument':
          return e.message ?? "Invalid data provided";

        case 'not-found':
          return e.message ?? "Data not found";

        case 'already-exists':
          return e.message ?? "Already exists";

        case 'resource-exhausted':
          return e.message ?? "Limit reached";

        case 'failed-precondition':
          return e.message ?? "Operation not allowed";

        case 'unauthenticated':
          return e.message ?? "Please sign in again";

        case 'permission-denied':
          return e.message ?? "You do not have permission for this shop";

        default:
          return e.message ?? "Something went wrong";
      }
    }

    return e.toString();
  }
}
