import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:shopfinder/app/utils/document_id.dart';
// lib/customer_widgets/add_banner_bottom_sheet.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:get/get.dart';

import '../../../widgets/xfile_image.dart';
import 'package:shopfinder/app/data/services/shop_global.dart';

import '../../../data/services/firestore_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../utils/image_crop_helper.dart';

class AddBannerBottomSheet {
  static void show({
    required BuildContext context,
    required Function(String imageUrl) onSave,
  }) {
    final shopId = ShopGlobal.instance.shopId;
    if (!validDocumentId(shopId)) {
      Get.snackbar('Shop unavailable', 'Reopen your dashboard and try again.');
      return;
    }
    var url = '';
    var urlVersion = 0;
    XFile? pickedImage;
    bool isUploading = false;
    final FirestoreService firestore = FirestoreService();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setState) => SafeArea(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                      left: 20,
                      right: 20,
                      top: 10,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Drag handle
                          Center(
                            child: Container(
                              width: 50,
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Title + Close
                          Row(
                            children: [
                              const Text(
                                "Add Banner",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),

                          // Instructions
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Text(
                              "• Recommended size: 1080×566 px (horizontal)\n"
                              "• Choose one: Upload from device or paste image URL",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.blue.shade800,
                                height: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Option 1: Upload Image
                          Text(
                            "Upload from Device",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () async {
                              final ImagePicker picker = ImagePicker();
                              final selectedImage = await picker.pickImage(
                                source: ImageSource.gallery,

                              );
                              if (context.mounted && selectedImage != null) {
                                final croppedImage =
                                    await ImageCropHelper.cropBannerImage(
                                      selectedImage,
                                    );

                                if (context.mounted && croppedImage != null) {
                                  pickedImage = croppedImage;
                                  url = '';
                                  urlVersion++;
                                  setState(() {});
                                }
                              }
                            },
                            child: Container(
                              height: 150,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color:
                                      pickedImage == null
                                          ? Colors.grey.shade300
                                          : Colors.blue,
                                  width: 2,
                                ),
                              ),
                              child:
                                  pickedImage == null
                                      ? Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_photo_alternate_outlined,
                                            size: 40,
                                            color: Colors.grey.shade600,
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            "Tap to select image",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      )
                                      : ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: XFileImage(
                                          file: pickedImage!,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                        ),
                                      ),
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Divider with "OR"
                          Row(
                            children: [
                              Expanded(
                                child: Divider(color: Colors.grey.shade300),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  "OR",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(color: Colors.grey.shade300),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Option 2: Direct URL
                          Text(
                            "Paste Image URL",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: ValueKey(urlVersion),
                            decoration: InputDecoration(
                              labelText: "Image URL",
                              hintText: "https://example.com/banner.jpg",
                              prefixIcon: const Icon(Icons.link),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Theme.of(context).primaryColor,
                                  width: 2,
                                ),
                              ),
                            ),
                            keyboardType: TextInputType.url,
                            onChanged: (value) {
                              url = value;
                              if (url.isNotEmpty) {
                                pickedImage =
                                    null; // Clear uploaded image if URL entered
                              }
                              setState(() {});
                            },
                          ),
                          const SizedBox(height: 10),

                          // Preview for URL
                          if (url.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: StableNetworkImage(
                                url.trim(),
                                height: 150,
                                fit: BoxFit.cover,
                                loadingBuilder: (
                                  context,
                                  child,
                                  loadingProgress,
                                ) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    height: 160,
                                    color: Colors.grey.shade200,
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                },
                                errorBuilder:
                                    (_, __, ___) => Container(
                                      height: 150,
                                      color: Colors.grey.shade100,
                                      child: const Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.error_outline,
                                              color: Colors.red,
                                            ),
                                            SizedBox(height: 8),
                                            Text(
                                              "Invalid image URL",
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                              ),
                            ),

                          const SizedBox(height: 32),

                          // Add Banner Button
                          ElevatedButton(
                            onPressed:
                                (pickedImage != null ||
                                        (url.isNotEmpty &&
                                            Uri.tryParse(
                                                  url.trim(),
                                                )?.isAbsolute ==
                                                true))
                                    ? () async {
                                      setState(() => isUploading = true);

                                      try {
                                        String finalImageUrl;

                                        if (pickedImage != null) {
                                          // Use reusable StorageService for banner upload
                                          finalImageUrl =
                                              await StorageService.uploadShopBanner(
                                                pickedImage!,
                                                shopId,
                                              );
                                        } else {
                                          // Direct URL from input
                                          finalImageUrl =
                                              url.trim();
                                        }

                                        if (ShopGlobal.instance.shopId != shopId) return;
                                        // Update Firestore: add banner URL to shop's banners array
                                        await firestore.updateShop(
                                          shopId,
                                          {
                                            'banners': FieldValue.arrayUnion([
                                              finalImageUrl,
                                            ]),
                                            'updatedAt':
                                                FieldValue.serverTimestamp(),
                                          },
                                        );

                                        if (ShopGlobal.instance.shopId != shopId) return;
                                        // Update local global state
                                        ShopGlobal.instance.addBanner(
                                          finalImageUrl,
                                        );
                                        try {
                                          await onSave(finalImageUrl);
                                        } catch (_) {
                                          // The banner is already saved; a UI refresh callback
                                          // must not turn a successful upload into an error.
                                        }

                                        // Success feedback
                                        Get.snackbar(
                                          "Success!",
                                          "Banner added successfully",
                                          backgroundColor: Colors.green,
                                          colorText: Colors.white,
                                          duration: const Duration(seconds: 3),
                                          snackPosition: SnackPosition.BOTTOM,
                                        );
                                      } catch (e) {
                                        print("Banner upload error: $e");
                                        Get.snackbar(
                                          "Error",
                                          "Failed to add banner. Please try again.",
                                          backgroundColor: Colors.red,
                                          colorText: Colors.white,
                                        );
                                      } finally {
                                        if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
                                          setState(() => isUploading = false);
                                          Navigator.pop(context);
                                        }
                                      }
                                    }
                                    : null,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child:
                                isUploading
                                    ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : const Text(
                                      "Add Banner",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
    );
  }
}
