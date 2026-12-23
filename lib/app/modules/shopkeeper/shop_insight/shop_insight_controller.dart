import 'package:shopfinder/app/utils/document_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';

class ShopInsightController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  final isLoading = true.obs;
  final isSaving = false.obs;
  final currentUrls = <String>[].obs;
  final pendingFiles = <XFile>[].obs;
  final insightLimit = 0.obs;
  final cardContentMode = 'products'.obs;

  late final String shopId;
  List<String> _originalUrls = <String>[];

  int get totalCount => currentUrls.length + pendingFiles.length;
  int get remainingSlots =>
      (insightLimit.value - totalCount).clamp(0, insightLimit.value).toInt();
  bool get hasInsightAccess => insightLimit.value > 0;
  bool get canAdd => hasInsightAccess && remainingSlots > 0 && !isSaving.value;

  @override
  void onInit() {
    super.onInit();
    shopId = UserGlobal.instance.shopId ?? '';
    loadInsights();
  }

  Future<void> loadInsights() async {
    if (!validDocumentId(shopId)) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    try {
      final doc = await _firestore.collection('shops').doc(shopId).get();
      final data = doc.data() ?? <String, dynamic>{};
      final rawImages = data['insightImages'] ?? data['insights'] ?? const [];
      final urls = rawImages is Iterable
          ? rawImages
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : <String>[];

      currentUrls.assignAll(urls);
      _originalUrls = List<String>.from(urls);
      pendingFiles.clear();
      insightLimit.value = _readInsightLimit(data['categoryLimits']);

      final rawMode = data['shopCardContentMode']?.toString().toLowerCase();
      cardContentMode.value = rawMode == 'insights' ? 'insights' : 'products';
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        'Error',
        'Failed to load Insights: $e',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  int _readInsightLimit(dynamic rawLimits) {
    if (rawLimits is! Map) return 0;
    const keys = ['Insight', 'Insights', 'insight', 'insights', 'insightPhotos'];
    for (final key in keys) {
      if (!rawLimits.containsKey(key)) continue;
      final value = rawLimits[key];
      if (value is num) return value.toInt().clamp(0, 1000).toInt();
      return (int.tryParse(value.toString()) ?? 0).clamp(0, 1000).toInt();
    }
    return 0;
  }

  Future<void> pickInsights() async {
    if (!hasInsightAccess) {
      Get.snackbar(
        'Insight is not in your package',
        'Upgrade to a package that includes an Insight photo limit.',
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
      return;
    }
    if (remainingSlots <= 0) {
      Get.snackbar(
        'Insight limit reached',
        'Your package allows ${insightLimit.value} Insight photos.',
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
      return;
    }

    final picked = await _picker.pickMultiImage(
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 82,
    );
    if (picked.isEmpty) return;

    final accepted = picked.take(remainingSlots).toList();
    pendingFiles.addAll(accepted);
    if (accepted.length < picked.length) {
      Get.snackbar(
        'Package limit applied',
        'Added ${accepted.length}. Your plan allows ${insightLimit.value} Insight photos in total.',
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
    }
  }

  void removeRemote(int index) {
    if (index >= 0 && index < currentUrls.length) currentUrls.removeAt(index);
  }

  void removePending(int index) {
    if (index >= 0 && index < pendingFiles.length) pendingFiles.removeAt(index);
  }

  Future<void> save() async {
    if (isClosed) return;
    if (!validDocumentId(shopId) || UserGlobal.instance.shopId != shopId) {
      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');
      return;
    }
    if (isSaving.value) return;
    if (!hasInsightAccess && totalCount > 0) {
      Get.snackbar(
        'Package required',
        'Your active package does not currently allow Insight photos.',
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
      return;
    }
    if (hasInsightAccess && totalCount > insightLimit.value) {
      Get.snackbar(
        'Too many Insight photos',
        'Remove ${totalCount - insightLimit.value} photo(s) to match your current package limit.',
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
      );
      return;
    }

    isSaving.value = true;
    try {
      final uploaded = <String>[];
      for (final file in pendingFiles) {
        uploaded.add(await StorageService.uploadShopInsight(file, shopId));
      }

      final finalUrls = <String>[...currentUrls, ...uploaded];
      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      await _firestore.collection('shops').doc(shopId).update({
        'insightImages': finalUrls,
        'shopCardContentMode': cardContentMode.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final removed = _originalUrls.where((url) => !currentUrls.contains(url));
      for (final url in removed) {
        try {
          await StorageService.deleteImage(url);
        } catch (_) {
          // The Firestore update is authoritative; storage cleanup is best effort.
        }
      }

      if (isClosed || UserGlobal.instance.shopId != shopId) return;
      currentUrls.assignAll(finalUrls);
      _originalUrls = List<String>.from(finalUrls);
      pendingFiles.clear();
      ShopGlobal.instance.updateInsightImages(finalUrls);
      ShopGlobal.instance.updateShopCardContentMode(cardContentMode.value);
      ShopGlobal.instance.refreshCurrentShop();

      Get.snackbar(
        'Insights updated',
        'Your Insight photos and shop-card display choice were saved.',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
      );
    } catch (e) {
      if (isClosed) return;
      Get.snackbar(
        'Error',
        'Failed to save Insights: $e',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      isSaving.value = false;
    }
  }
}
