import 'package:cloud_functions/cloud_functions.dart';
import 'package:get/get.dart';

import '../../../data/models/referal_model.dart';

class ViewAllReferralNetworkController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxList<ReferralNetworkLevel1> allNetwork = <ReferralNetworkLevel1>[].obs;
  final RxList<ReferralNetworkLevel1> filteredNetwork =
      <ReferralNetworkLevel1>[].obs;
  final RxString searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadAllNetwork();
  }

  Future<void> loadAllNetwork() async {
    isLoading.value = true;

    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('getReferralNetwork')
          .call();
      final payload = Map<String, dynamic>.from(result.data as Map);
      final rawLevel1 = (payload['level1'] as List?) ?? const [];

      final network = rawLevel1.map((raw) {
        final data = Map<String, dynamic>.from(raw as Map);
        final rawLevel2 = (data['level2'] as List?) ?? const [];
        final level2 = rawLevel2.map((rawChild) {
          final child = Map<String, dynamic>.from(rawChild as Map);
          return ReferralNetworkLevel2(
            uid: (child['uid'] ?? '').toString(),
            name: (child['name'] ?? 'User').toString(),
            joined: DateTime.fromMillisecondsSinceEpoch(
              (child['joinedAt'] as num?)?.toInt() ?? 0,
            ),
            earningsFromThis: 0.0,
          );
        }).toList();

        return ReferralNetworkLevel1(
          uid: (data['uid'] ?? '').toString(),
          name: (data['name'] ?? 'User').toString(),
          joined: DateTime.fromMillisecondsSinceEpoch(
            (data['joinedAt'] as num?)?.toInt() ?? 0,
          ),
          level2Users: level2,
          earningsFromThisBranch: 0.0,
        );
      }).toList();

      allNetwork.assignAll(network);
      filteredNetwork.assignAll(network);
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar('Error', e.message ?? 'Failed to load referral network');
    } catch (_) {
      Get.snackbar('Error', 'Failed to load referral network');
    } finally {
      isLoading.value = false;
    }
  }

  void filterNetwork(String query) {
    searchQuery.value = query;
    if (query.isEmpty) {
      filteredNetwork.assignAll(allNetwork);
      return;
    }

    filteredNetwork.assignAll(
      allNetwork.where(
        (user) => user.name.toLowerCase().contains(query.toLowerCase()),
      ),
    );
  }
}
