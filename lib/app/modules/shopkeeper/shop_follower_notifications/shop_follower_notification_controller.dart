import 'package:shopfinder/app/utils/document_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/user_global.dart';

class ShopFollowerNotificationController extends GetxController {
  final titleController = TextEditingController();
  final messageController = TextEditingController();
  final type = 'shop_update'.obs;
  final isSending = false.obs;
  final limit = 0.obs;
  final followers=RxnInt();
  final used = 0.obs;
  final isLoadingAllowance = true.obs;

  final String? shopId = UserGlobal.instance.shopId;
  bool Function()? sheetIsCurrent;
  int get remaining => (limit.value - used.value).clamp(0, limit.value).toInt();

  @override
  void onInit() {
    super.onInit();
    loadAllowance();
  }

  @override
  void onClose() {
    titleController.dispose();
    messageController.dispose();
    super.onClose();
  }

  Future<void> loadAllowance() async {
    final id = shopId;
    if (isClosed) return;
    if (!validDocumentId(id) || id != UserGlobal.instance.shopId) {
      isLoadingAllowance.value = false;
      return;
    }
    isLoadingAllowance.value = true;
    try {
      final doc = await FirebaseFirestore.instance.collection('shops').doc(id).get();
      if (isClosed) return;
      final data = doc.data() ?? const <String, dynamic>{};
      final limits = Map<String, dynamic>.from(data['categoryLimits'] as Map? ?? const {});
      limit.value = _toInt(limits['notifications']);
      used.value = _toInt(data['notificationUsage']);
      try{
        final reply=await FirebaseFunctions.instance.httpsCallable('getShopFollowerCount').call({'shopId':id});
        followers.value=_toInt(reply.data['count']);
      }catch(_){followers.value=null;}
    } catch (_) {
      if (!isClosed) {
        limit.value = 0;
        Get.snackbar('Unavailable', 'Could not load notification allowance.');
      }
    } finally {
      if (!isClosed) isLoadingAllowance.value = false;
    }
  }

  int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> send() async {
    final id = shopId;
    if (isClosed || isSending.value) return;
    final title = titleController.text.trim();
    final message = messageController.text.trim();
    if (!validDocumentId(id) || id != UserGlobal.instance.shopId) {
      Get.snackbar('Shop required', 'No shop is linked to this account.');
      return;
    }
    if (title.isEmpty || message.isEmpty) {
      Get.snackbar('Missing details', 'Enter both a title and message.');
      return;
    }
    if (title.length > 60 || message.length > 250) {
      Get.snackbar('Message too long', 'Title can be 60 characters and message 250 characters.');
      return;
    }
    if (limit.value <= 0 || remaining <= 0) {
      Get.snackbar('Package limit reached', 'No follower notifications remain in the active package.');
      return;
    }

    isSending.value = true;
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('sendShopFollowerNotification')
          .call({
        'shopId': id,
        'type': type.value,
        'title': title,
        'message': message,
      });
      if (isClosed || sheetIsCurrent?.call() != true) return;
      final data = Map<String, dynamic>.from(result.data as Map);
      used.value = _toInt(data['used']);
      limit.value = _toInt(data['limit']);
      titleController.clear();
      messageController.clear();
      Get.back();
      Get.snackbar('Announcement published',data['status']=='push_failed'?
        'Saved to announcements. Push delivery unconfirmed. Avoid reposting.':'Submitted for delivery to followers with alerts enabled.');
    } on FirebaseFunctionsException catch (e) {
      if (isClosed) return;
      Get.snackbar('Unable to send', e.message ?? e.code);
      await loadAllowance();
    } catch (e) {
      if (isClosed) return;
      Get.snackbar('Unable to send', e.toString());
    } finally {
      isSending.value = false;
    }
  }
}
