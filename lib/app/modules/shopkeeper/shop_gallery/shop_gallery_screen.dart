import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:shopfinder/app/widgets/shop_unavailable.dart';
import 'package:shopfinder/app/utils/document_id.dart';
// lib/modules/shopkeeper/shop_gallery/shop_gallery_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/xfile_image.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../../widgets/custom_button.dart';
import '../../../../widgets/loading_widget.dart';
import 'shop_gallery_controller.dart';

class ShopGalleryScreen extends StatelessWidget {
  final controller = Get.find<ShopGalleryController>();

  ShopGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!validDocumentId(controller.shopId)) return const ShopUnavailable();
    return Scaffold(
      appBar: AppBar(
        title: const Text("Update Shop Images"),
        backgroundColor: AppColors.white,
        elevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const LoadingWidget();

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Shop Logo
            const Text(
              "Shop Logo *",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: controller.pickLogo,
              onLongPress: () {
                _showImagePreview(
                  controller.logoFile.value != null
                      ? controller.logoFile.value!.path
                      : controller.currentLogoUrl.value,
                  context,
                );
              },
              child: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border, width: 2),
                  borderRadius: BorderRadius.circular(20),
                  color: AppColors.white,
                ),
                child:
                    controller.logoFile.value == null &&
                            controller.currentLogoUrl.value.isEmpty
                        ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo,
                              size: 40,
                              color: AppColors.primary,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              "Tap to change shop logo",
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        )
                        : ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: controller.logoFile.value != null
                              ? XFileImage(
                                  file: controller.logoFile.value!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                )
                              : StableNetworkImage(
                                  controller.currentLogoUrl.value,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primary,
                                      ),
                                    );
                                  },
                                ),
                        ),
              ),
            ),

            const SizedBox(height: 30),

            // Gallery Images
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Gallery Images (up to 5)",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed:
                      controller.galleryFiles.length < 5
                          ? controller.pickGalleryImages
                          : null,
                  icon: Icon(
                    Icons.add_photo_alternate,
                    color:
                        controller.galleryFiles.length < 5
                            ? AppColors.primary
                            : Colors.grey,
                    size: 28,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Obx(() {
              final allImages = controller.displayGalleryImages;
              if (allImages.isEmpty) {
                return Center(
                  child: Text(
                    "No gallery images added yet",
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                );
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1,
                ),
                itemCount: allImages.length,
                itemBuilder: (ctx, i) {
                  final image = allImages[i];
                  final isLocal = image['isLocal'] as bool;

                  return GestureDetector(
                    onTap: () => _showImagePreview(image['path'], ctx),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child:
                              isLocal
                                  ? XFileImage.fromPath(
                                    path: image['path'],
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                  )
                                  : StableNetworkImage(
                                    image['path'],
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    loadingBuilder: (
                                      context,
                                      child,
                                      loadingProgress,
                                    ) {
                                      if (loadingProgress == null) return child;
                                      return Center(
                                        child: CircularProgressIndicator(
                                          color: AppColors.primary,
                                        ),
                                      );
                                    },
                                  ),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: GestureDetector(
                            onTap: () => controller.removeGalleryImage(i),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
          ],
        );
      }),
      bottomNavigationBar: Obx(
        () => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12),
            ],
          ),
          child: CustomButton(
            text: "Save Changes",
            onPressed:
                controller.isLoading.value ? null : controller.updateGallery,
            isLoading: controller.isLoading.value,
            height: 48,
          ),
        ),
      ),
    );
  }

  void _showImagePreview(String imagePath, BuildContext context) {
    bool isLocal = imagePath.startsWith('/');

    Get.bottomSheet(
      Container(
        height: Get.height * 0.60, // Covers ~1/3 of screen
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child:
                      isLocal
                          ? XFileImage.fromPath(path: imagePath, fit: BoxFit.contain)
                          : StableNetworkImage(imagePath, fit: BoxFit.contain),
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                "Close",
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}
