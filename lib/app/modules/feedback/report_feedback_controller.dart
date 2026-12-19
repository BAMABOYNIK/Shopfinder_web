import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/services/user_global.dart';

class ReportFeedbackController extends GetxController {
  static const int maxAttachmentBytes = 8 * 1024 * 1024;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  final RxString selectedType = 'issue'.obs;
  final RxString selectedCategory = 'General'.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isPickingAttachment = false.obs;
  final Rxn<XFile> selectedAttachment = Rxn<XFile>();
  final Rxn<Uint8List> selectedAttachmentBytes = Rxn<Uint8List>();
  final RxString selectedAttachmentContentType = ''.obs;

  final List<String> categories = const [
    'General',
    'Account / Login',
    'Shop',
    'Products',
    'Orders / Enquiries',
    'Payments / Recharge',
    'Location / Maps',
    'Notifications',
    'Performance',
    'UI / UX',
    'Feature Request',
    'Other',
  ];

  Stream<QuerySnapshot<Map<String, dynamic>>>? get userReportsStream {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    return _firestore
        .collection('feedbackReports')
        .where('userId', isEqualTo: uid)
        .snapshots();
  }

  String get attachmentSizeLabel {
    final bytes = selectedAttachmentBytes.value?.lengthInBytes ?? 0;
    if (bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void selectType(String type) {
    if (type == 'issue' || type == 'suggestion') {
      selectedType.value = type;
      if (type == 'suggestion' && selectedCategory.value == 'General') {
        selectedCategory.value = 'Feature Request';
      }
    }
  }

  Future<void> pickAttachment(ImageSource source) async {
    if (isPickingAttachment.value || isSubmitting.value) return;

    isPickingAttachment.value = true;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        Get.snackbar(
          'Could not use image',
          'The selected image is empty. Please choose another image.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      if (bytes.lengthInBytes > maxAttachmentBytes) {
        Get.snackbar(
          'Image is too large',
          'Please choose an image smaller than 8 MB.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.shade700,
          colorText: Colors.white,
        );
        return;
      }

      selectedAttachment.value = picked;
      selectedAttachmentBytes.value = bytes;
      selectedAttachmentContentType.value = _contentTypeFor(picked);
    } on Exception {
      Get.snackbar(
        'Could not add image',
        'Please check camera/photo permission and try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } finally {
      isPickingAttachment.value = false;
    }
  }

  void removeAttachment() {
    if (isSubmitting.value) return;
    selectedAttachment.value = null;
    selectedAttachmentBytes.value = null;
    selectedAttachmentContentType.value = '';
  }

  Future<void> submitReport() async {
    final user = _auth.currentUser;
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();

    if (user == null) {
      Get.snackbar(
        'Sign in required',
        'Please sign in again before sending feedback.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (title.length < 4) {
      Get.snackbar(
        'Add a title',
        'Please enter a short title with at least 4 characters.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (description.length < 10) {
      Get.snackbar(
        'Add more details',
        'Please describe the issue or suggestion in at least 10 characters.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    isSubmitting.value = true;
    Reference? uploadedAttachmentRef;

    try {
      final profile = UserGlobal.instance;
      final reportRef = _firestore.collection('feedbackReports').doc();

      var attachmentUrl = '';
      var attachmentPath = '';
      var attachmentName = '';
      var attachmentContentType = '';
      var attachmentSize = 0;

      final attachment = selectedAttachment.value;
      final attachmentBytes = selectedAttachmentBytes.value;
      if (attachment != null && attachmentBytes != null) {
        attachmentName = _safeFileName(attachment.name);
        attachmentContentType = selectedAttachmentContentType.value.isNotEmpty
            ? selectedAttachmentContentType.value
            : _contentTypeFor(attachment);
        attachmentSize = attachmentBytes.lengthInBytes;
        attachmentPath =
            'feedback_reports/${user.uid}/${reportRef.id}/$attachmentName';

        uploadedAttachmentRef = _storage.ref(attachmentPath);
        await uploadedAttachmentRef.putData(
          attachmentBytes,
          SettableMetadata(
            contentType: attachmentContentType,
            customMetadata: {
              'reportId': reportRef.id,
              'userId': user.uid,
            },
          ),
        );
        attachmentUrl = await uploadedAttachmentRef.getDownloadURL();
      }

      await reportRef.set({
        'userId': user.uid,
        'userName': profile.fullName ?? user.displayName ?? '',
        'userEmail': profile.email ?? user.email ?? '',
        'userRole': profile.role ?? 'customer',
        'shopId': profile.shopId ?? '',
        'type': selectedType.value,
        'category': selectedCategory.value,
        'title': title,
        'description': description,
        'attachmentUrl': attachmentUrl,
        'attachmentPath': attachmentPath,
        'attachmentName': attachmentName,
        'attachmentContentType': attachmentContentType,
        'attachmentSize': attachmentSize,
        'status': 'open',
        'adminNote': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      titleController.clear();
      descriptionController.clear();
      selectedAttachment.value = null;
      selectedAttachmentBytes.value = null;
      selectedAttachmentContentType.value = '';

      Get.snackbar(
        'Submitted',
        selectedType.value == 'issue'
            ? 'Your issue has been reported. Thank you for helping us improve.'
            : 'Your suggestion has been submitted. Thank you for the idea!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade600,
        colorText: Colors.white,
      );
    } on FirebaseException catch (e) {
      if (uploadedAttachmentRef != null) {
        try {
          await uploadedAttachmentRef.delete();
        } catch (_) {}
      }
      Get.snackbar(
        'Could not submit',
        e.message ?? 'Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } catch (_) {
      if (uploadedAttachmentRef != null) {
        try {
          await uploadedAttachmentRef.delete();
        } catch (_) {}
      }
      Get.snackbar(
        'Could not submit',
        'Something went wrong. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  String _contentTypeFor(XFile file) {
    final mimeType = file.mimeType?.trim().toLowerCase();
    if (mimeType != null && mimeType.startsWith('image/')) return mimeType;

    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.gif')) return 'image/gif';
    if (name.endsWith('.heic') || name.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }

  String _safeFileName(String original) {
    final cleaned = original
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final fallback = 'attachment_${DateTime.now().millisecondsSinceEpoch}.jpg';
    return cleaned.isEmpty ? fallback : cleaned;
  }

  @override
  void onClose() {
    titleController.dispose();
    descriptionController.dispose();
    super.onClose();
  }
}
