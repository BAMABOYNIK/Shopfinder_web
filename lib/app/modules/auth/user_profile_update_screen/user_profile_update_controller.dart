import 'package:shopfinder/app/utils/document_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shopfinder/app/data/services/firestore_service.dart'; // ← import this
import 'package:shopfinder/app/data/services/storage_service.dart'; // ← import this
import 'package:shopfinder/app/data/services/user_global.dart';

class UserProfileUpdateController extends GetxController {
  final UserGlobal user = UserGlobal.instance;
  final FirestoreService firestoreService = FirestoreService();

  // ── Observables ────────────────────────────────────────────────
  final RxBool isLoading = false.obs;

  final RxString profileImagePath = ''.obs; // local file path
  final RxString profileImageUrl = ''.obs; // current / new download URL

  final fullNameController = TextEditingController();
  final dobController = TextEditingController();

  final houseNoController = TextEditingController();
  final areaController = TextEditingController();
  final streetController = TextEditingController();
  final cityController = TextEditingController();
  final pincodeController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  final ImagePicker _picker = ImagePicker();

  @override
  void onInit() {
    super.onInit();
    _loadCurrentUserData();
  }

  void _loadCurrentUserData() {
    profileImageUrl.value = user.profileImage ?? '';
    fullNameController.text = user.fullName ?? '';

    if (user.dob != null && user.dob!.isNotEmpty) {
      dobController.text = user.dob!;
    }

    final addr = user.address;
    if (addr != null) {
      houseNoController.text = addr['houseNo']?.toString() ?? '';
      areaController.text = addr['area']?.toString() ?? '';
      streetController.text = addr['street']?.toString() ?? '';
      cityController.text = addr['city']?.toString() ?? '';
      pincodeController.text = addr['pincode']?.toString() ?? '';
    }
  }

  Future<void> pickProfileImage({required bool fromCamera}) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 640,
        maxHeight: 640,
      );

      if (pickedFile != null) {
        profileImagePath.value = pickedFile.path;
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to pick image: $e');
    }
  }

  void showImagePickerBottomSheet() {
    Get.bottomSheet(
      Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            const Text(
              "Change Profile Photo",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.blue),
              title: const Text("Take Photo"),
              onTap: () {
                Get.back();
                pickProfileImage(fromCamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.green),
              title: const Text("Choose from Gallery"),
              onTap: () {
                Get.back();
                pickProfileImage(fromCamera: false);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  Future<void> selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (!isClosed && picked != null) {
      dobController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  // ── Main Update Function ───────────────────────────────────────
  Future<void> updateProfile(BuildContext context) async {
    if (isClosed || isLoading.value || formKey.currentState?.validate() != true) return;
    final uid = user.userId;
    if (!validDocumentId(uid)) {
      Get.snackbar('Sign in required', 'Please sign in to update your profile.');
      return;
    }

    isLoading.value = true;

    try {
      String? newProfileUrl = profileImageUrl.value;

      // 1. Upload new photo if selected
      if (profileImagePath.isNotEmpty) {
        final file = XFile(profileImagePath.value);
        final uploadedUrl = await StorageService.uploadUserProfile(
          user.userId,
          file,
        );

        if (uploadedUrl != null) {
          newProfileUrl = uploadedUrl;

          // Optional: delete old photo if exists and different
          if (profileImageUrl.value.isNotEmpty &&
              profileImageUrl.value != newProfileUrl) {
            await StorageService.deleteImage(profileImageUrl.value);
          }
        } else {
          Get.snackbar('Upload Failed', 'Could not upload profile photo');
          // continue anyway or return;
        }
      }

      if (isClosed || uid != user.userId) return;
      // 2. Prepare data to update
      final Map<String, dynamic> updatedData = {
        'fullName': fullNameController.text.trim(),
        'dob': dobController.text.trim(),
        if (newProfileUrl != null && newProfileUrl.isNotEmpty)
          'profileImage': newProfileUrl,
        'address': {
          'houseNo': houseNoController.text.trim(),
          'area': areaController.text.trim(),
          'street': streetController.text.trim(),
          'city': cityController.text.trim(),
          'pincode': pincodeController.text.trim(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // 3. Update Firestore
      await firestoreService.updateUser(uid, updatedData);
      if (isClosed || uid != user.userId) return;
      // In your controller after successful Firestore update
      UserGlobal.instance.updateFullName(fullNameController.text.trim());
      UserGlobal.instance.updateDob(dobController.text.trim());
      UserGlobal.instance.updateProfileImage(newProfileUrl);
      UserGlobal.instance.updateAddress({
        'houseNo': houseNoController.text.trim(),
        'area': areaController.text.trim(),
        'street': streetController.text.trim(),
        'city': cityController.text.trim(),
        'pincode': pincodeController.text.trim(),
      });

      // Very important:
      UserGlobal.instance.refreshCurrentUser();
      if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
      Navigator.of(context).pop();
      Get.snackbar(
        'Success',
        'Profile updated successfully',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to update profile: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    fullNameController.dispose();
    dobController.dispose();
    houseNoController.dispose();
    areaController.dispose();
    streetController.dispose();
    cityController.dispose();
    pincodeController.dispose();
    super.onClose();
  }
}
