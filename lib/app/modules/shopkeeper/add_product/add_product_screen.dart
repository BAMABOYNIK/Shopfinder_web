import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:shopfinder/app/widgets/form_controller_state.dart';
// Revamped Add Product Screen UI (Structured, Informative, Section-wise Cards)
// NOTE: Replace your AddProductScreen with this improved version.

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../widgets/xfile_image.dart';

import '../../../../widgets/custom_button.dart';
import '../../../../widgets/custom_input_field.dart';
import '../../../data/services/shop_global.dart';
import '../../../utils/app_colors.dart';
import '../../../routes/app_routes.dart';
import 'add_product_controller.dart';
import '../../../widgets/product_video_player.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState
    extends FormControllerState<AddProductScreen, AddProductController> {
  @override
  AddProductController createController() => AddProductController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          controller.isEditMode.value ? "Update Product" : "Add Product",
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Form(
        key: controller.formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardSection(
                "Images",
                "Upload a clear main image of the product. You can also add up to 4 gallery images.",
                [
                  // Main Image
                  GestureDetector(
                    onTap: controller.pickMainImage,
                    child: Obx(() {
                      final file = controller.mainImage.value;
                      final url = controller.currentMainImageUrl.value;
                      return Stack(
                        children: [
                          _imageBox(file, url, "Main Image *"),
                          if (file != null || url.isNotEmpty)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: GestureDetector(
                                onTap: controller.clearMainImage,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    }),
                  ),
                  const SizedBox(height: 16),

                  // Gallery Images Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Gallery Images (up to 4)",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        onPressed:
                            controller.galleryImages.length < 4
                                ? controller.pickGallery
                                : null,
                        tooltip:
                            controller.galleryImages.length >= 4
                                ? "Maximum 4 images"
                                : "Add image",
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),
                  Obx(
                    () => Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        // Current gallery images from server
                        ...controller.currentGalleryUrls.asMap().entries.map((
                          entry,
                        ) {
                          final index = entry.key;
                          final url = entry.value;
                          return Stack(
                            children: [
                              _galleryPreviewUrl(url),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap:
                                      () => controller
                                          .removeExistingGalleryImage(index),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                        // Newly picked gallery images
                        ...controller.galleryImages.asMap().entries.map((
                          entry,
                        ) {
                          final index = entry.key;
                          final file = entry.value;
                          return Stack(
                            children: [
                              _galleryPreview(file),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap:
                                      () => controller.galleryImages.removeAt(
                                        index,
                                      ),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),

                  if ((controller.galleryImages.length +
                          controller.currentGalleryUrls.length) <
                      4)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        "${4 - (controller.galleryImages.length + controller.currentGalleryUrls.length)} more image(s) can be added",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],
              ),

              _cardSection(
                "Basic Information",
                "Enter the main details of your product. Product Name & Category are mandatory.",
                [
                  CustomInputField(
                    label: "Product Name *",
                    controller: controller.productName,
                    validator: (p0) {
                      if (p0!.isEmpty) {
                        return "Please enter a product name";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  CustomInputField(
                    label: "Product Description (optional)",
                    controller: controller.description,
                    maxLines: 3,
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 5, bottom: 4),
                    child: Text(
                      "Appears below the product name on product cards. Long descriptions end with ...",
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildCategoryPicker(),
                  const SizedBox(height: 16),
                  _buildCollectionPicker(),
                ],
              ),

              _cardSection(
                'Product Video (Optional)',
                'One video per product, maximum 20 seconds and 25 MB. Your package controls how many products can have videos.',
                [
                  Obx(() {
                    final picked = controller.selectedVideo.value;
                    final existing = controller.currentVideoUrl.value;
                    final limit = controller.videoLimit.value;
                    final used = controller.videoUsed.value;
                    final busy = controller.videoBusy.value;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Video slots: $used / $limit used · ${controller.videoRemaining} remaining',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        if (limit > 0) LinearProgressIndicator(
                          value: (used / limit).clamp(0.0, 1.0).toDouble(),
                          minHeight: 6,
                        ),
                        const SizedBox(height: 12),
                        if (picked != null) ...[
                          Text('Selected: ${picked.name}', maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          TextButton.icon(
                            onPressed: () => showLocalProductVideoPreview(context, picked.path),
                            icon: const Icon(Icons.play_circle_outline),
                            label: const Text('Preview selected video'),
                          ),
                          TextButton.icon(
                            onPressed: () => controller.selectedVideo.value = null,
                            icon: const Icon(Icons.close),
                            label: const Text('Remove selected video'),
                          ),
                        ] else if (existing.isNotEmpty) ...[
                          TextButton.icon(
                            onPressed: () => showProductVideoPreview(context, existing),
                            icon: const Icon(Icons.play_circle_outline),
                            label: const Text('Preview current video'),
                          ),
                          TextButton.icon(
                            onPressed: busy ? null : () async {
                              final yes = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Delete product video?'),
                                  content: const Text('The video will be removed and its slot freed.'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false),
                                        child: const Text('Cancel')),
                                    TextButton(onPressed: () => Navigator.pop(context, true),
                                        child: const Text('Delete')),
                                  ],
                                ),
                              );
                              if (yes == true) await controller.deleteProductVideo();
                            },
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete current video'),
                          ),
                        ],
                        if (!controller.canAddVideo)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text('Video limit reached. Delete an existing video or upgrade.',
                                style: TextStyle(color: Colors.orange.shade800)),
                          ),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          OutlinedButton.icon(
                            onPressed: busy || !controller.canAddVideo
                                ? null : () => controller.pickProductVideo(ImageSource.camera),
                            icon: const Icon(Icons.videocam_outlined),
                            label: const Text('Record (max 20 sec)'),
                          ),
                          OutlinedButton.icon(
                            onPressed: busy || !controller.canAddVideo
                                ? null : () => controller.pickProductVideo(ImageSource.gallery),
                            icon: const Icon(Icons.video_library_outlined),
                            label: Text(existing.isEmpty ? 'Upload video' : 'Replace video'),
                          ),
                        ]),
                      ],
                    );
                  }),
                ],
              ),

              _cardSection(
                "General Attributes",
                "General product attributes that are common for almost all categories.",
                [ CustomInputField(
                  label: "MRP",
                  controller: controller.mrp,
                  keyboardType: TextInputType.number,
                ),
                  const SizedBox(height: 12),
                  CustomInputField(
                    label: "Selling Price *",
                    keyboardType: TextInputType.number,

                    controller: controller.sellingPrice,
                    validator: (p0) {
                      if (p0!.isEmpty) {
                        return "Please enter a selling price";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  CustomInputField(
                    label: "Brand",
                    controller: controller.brand,
                  ),
                  const SizedBox(height: 12),
                  CustomInputField(
                    label: "Weight",
                    controller: controller.weight,
                  ),
                  const SizedBox(height: 12),
                  CustomInputField(
                    label: "Unit",
                    controller: controller.unit,
                    keyboardType: TextInputType.numberWithOptions(),
                  ),
                  const SizedBox(height: 12),

                  CustomInputField(
                    label: "Expiry Date",
                    controller: controller.expiryDate,
                    keyboardType: TextInputType.datetime,
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Text("In Stock"),
                      Obx(
                        () => Switch(
                          value: controller.inStock.value,
                          onChanged: controller.toggleInStock,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              _cardSection(
                "Category Specific Attributes",
                "These attributes change depending on the selected category. Add custom fields if needed.",
                [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Attributes",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle,
                          color: AppColors.primary,
                        ),
                        onPressed: () => openAddFieldSheet,
                      ),
                    ],
                  ),
                  Obx(
                    () => Column(
                      children:
                          controller.categorySpecific.entries.map((e) {
                            final key = e.key;
                            final value = e.value;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(key.capitalize!),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.remove_circle,
                                        color: Colors.red,
                                      ),
                                      onPressed:
                                          () => controller.removeField(key),
                                    ),
                                  ],
                                ),
                                if (value is RxList<String>)
                                  Column(
                                    children: [
                                      Obx(
                                        () => Column(
                                          children:
                                              value.asMap().entries.map((
                                                entry,
                                              ) {
                                                final idx = entry.key;
                                                return Row(
                                                  children: [
                                                    Expanded(
                                                      child: CustomInputField(
                                                        label: "",
                                                        onChanged:
                                                            (v) =>
                                                                value[idx] = v,
                                                      ),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons
                                                            .remove_circle_outline,
                                                        color: Colors.red,
                                                      ),
                                                      onPressed:
                                                          () => controller
                                                              .removeArrayItem(
                                                                key,
                                                                idx,
                                                              ),
                                                    ),
                                                  ],
                                                );
                                              }).toList(),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: TextButton.icon(
                                          onPressed:
                                              () =>
                                                  controller.addArrayItem(key),
                                          icon: const Icon(Icons.add),
                                          label: const Text("Add Value"),
                                        ),
                                      ),
                                    ],
                                  )
                                else if (value is TextEditingController)
                                  CustomInputField(
                                    label: "",
                                    controller: value,
                                  ),
                                const SizedBox(height: 12),
                              ],
                            );
                          }).toList(),
                    ),
                  ),
                ],
              ),

             /* _cardSection(
                "Additional Settings",
                "Mark this product as a special/highlighted item if you want it to appear separately.",
                [
                  Row(
                    children: [
                      const Text("Is Special Item"),
                      Obx(
                        () => Checkbox(
                          value: controller.isSpecialItem.value,
                          onChanged: controller.toggleSpecialItem,
                        ),
                      ),
                    ],
                  ),
                ],
              ),*/

              const SizedBox(height: 20),
              Obx(
                () => CustomButton(
                  text:
                      controller.isEditMode.value
                          ? "Update Product"
                          : "Add Product",
                  onPressed: controller.submitProduct,
                  isLoading: controller.isLoading.value,
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  /////////////-------------UPDATE CODE -------------/////////////

  Widget _galleryPreviewUrl(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: StableNetworkImage(url,  width: 80, height: 80, fit: BoxFit.cover),
    );
  }

  Widget _imageBox(XFile? file, String url, String label) {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child:
          file != null
              ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: XFileImage(file: file, fit: BoxFit.cover),
              )
              : url.isNotEmpty
              ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: StableNetworkImage(url,  fit: BoxFit.cover),
              )
              : Center(child: Text(label)),
    );
  }

  /////////////-------------UPDATE CODE -------------/////////////
  // ---------------------- UI Helper Widgets ----------------------

  Widget _cardSection(String title, String subtitle, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.withOpacity(0.2),
          strokeAlign: 0.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _galleryPreview(XFile file) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: XFileImage(
        file: file,
        width: 80,
        height: 80,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _buildCollectionPicker() {
    return Obx(() {
      final roots = controller.rootCollections;
      final subs = controller.availableSubCollections;
      final thirds = controller.availableThirdCollections;
      final selectedRootId =
          controller.selectedCollection.value?.collectionId ?? '';
      final selectedSubId =
          controller.selectedSubCollection.value?.collectionId ?? '';
      final selectedThirdId =
          controller.selectedThirdCollection.value?.collectionId ?? '';

      final selectedNames = <String>[
        if (controller.selectedCollection.value != null)
          controller.selectedCollection.value!.name,
        if (controller.selectedSubCollection.value != null)
          controller.selectedSubCollection.value!.name,
        if (controller.selectedThirdCollection.value != null)
          controller.selectedThirdCollection.value!.name,
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Collection path (optional)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: () async {
                  await Get.toNamed(AppRoutes.collectionManagement);
                  await controller.loadShopCollections();
                },
                child: const Text('Manage'),
              ),
            ],
          ),
          Text(
            'Collections are created by you and can be organized inside other collections.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          if (selectedNames.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_tree_outlined,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Product will be added to ${selectedNames.join(' → ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: selectedRootId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Collection',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              filled: true,
              fillColor: AppColors.white,
            ),
            items: [
              const DropdownMenuItem<String>(
                value: '',
                child: Text('All / no collection'),
              ),
              ...roots.map(
                (item) => DropdownMenuItem<String>(
                  value: item.collectionId,
                  child: Text(item.name),
                ),
              ),
            ],
            onChanged: controller.collectionsLoading.value
                ? null
                : controller.selectCollectionById,
          ),
          if (controller.selectedCollection.value != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedSubId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: controller.selectedCollection.value == null
                    ? 'Collection'
                    : 'Inside ${controller.selectedCollection.value!.name}',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
                fillColor: AppColors.white,
              ),
              items: [
                DropdownMenuItem<String>(
                  value: '',
                  child: Text(
                    'Use ${controller.selectedCollection.value?.name ?? 'selected collection'}',
                  ),
                ),
                ...subs.map(
                  (item) => DropdownMenuItem<String>(
                    value: item.collectionId,
                    child: Text(item.name),
                  ),
                ),
              ],
              onChanged: controller.selectSubCollectionById,
            ),
          ],
          if (controller.selectedSubCollection.value != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: selectedThirdId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: controller.selectedSubCollection.value == null
                    ? 'Collection'
                    : 'Inside ${controller.selectedSubCollection.value!.name}',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
                fillColor: AppColors.white,
              ),
              items: [
                DropdownMenuItem<String>(
                  value: '',
                  child: Text(
                    'Use ${controller.selectedSubCollection.value?.name ?? 'selected collection'}',
                  ),
                ),
                ...thirds.map(
                  (item) => DropdownMenuItem<String>(
                    value: item.collectionId,
                    child: Text(item.name),
                  ),
                ),
              ],
              onChanged: controller.selectThirdCollectionById,
            ),
          ],
          if (roots.isEmpty && !controller.collectionsLoading.value) ...[
            const SizedBox(height: 8),
            Text(
              'No collections yet. Tap Manage to create your collection structure.',
              style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
            ),
          ],
        ],
      );
    });
  }

  Widget _buildCategoryPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Category *",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _showCategoryDropdown,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.white,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Obx(
                    () => Text(
                      controller.selectedCategory.value?['categoryName'] ??
                          "Choose product category",
                      style: TextStyle(
                        fontSize: 15,
                        color:
                            controller.selectedCategory.value == null
                                ? Colors.grey.shade600
                                : AppColors.textPrimary,
                        fontWeight:
                            controller.selectedCategory.value != null
                                ? FontWeight.w600
                                : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCategoryDropdown() {
    final shopCategories = ShopGlobal.instance.shopCategories ?? [];

    if (shopCategories.isEmpty) {
      Get.snackbar(
        "No Categories",
        "Your shop has no categories yet",
        backgroundColor: Colors.orange,
      );
      return;
    }

    Get.bottomSheet(
      Container(
        height: Get.height * 0.6,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                "Select Product Category",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: shopCategories.length,
                separatorBuilder:
                    (_, __) => Divider(height: 1, color: Colors.grey.shade200),
                itemBuilder: (context, index) {
                  final cat = shopCategories[index];
                  final isSelected =
                      controller.selectedCategory.value?['categoryId'] ==
                      cat['categoryId'];

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.category_outlined,
                      color:
                          isSelected ? AppColors.primary : Colors.grey.shade500,
                    ),
                    title: Text(
                      cat['categoryName'] ?? "",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color:
                            isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                      ),
                    ),
                    trailing:
                        isSelected
                            ? Icon(
                              Icons.check_circle,
                              color: AppColors.primary,
                              size: 24,
                            )
                            : null,
                    onTap: () {
                      controller.onCategorySelected(cat);
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  void openAddFieldSheet(BuildContext context) {
    final fieldName = controller.newAttributeField();
    final isArray = false.obs;

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Add Specific Attribute",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              CustomInputField(
                label: "Attribute Name * (e.g. sizes)",
                controller: fieldName,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text("Is Array? (e.g. sizes, colors)"),
                  Obx(
                    () => Checkbox(
                      value: isArray.value,
                      onChanged: (v) => isArray.value = v!,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              CustomButton(
                text: "Add",
                onPressed: () {
                  if (!mounted) return;
                  final name = fieldName.text.trim();
                  if (name.isEmpty) {
                    Get.snackbar("Error", "Enter attribute name");
                    return;
                  }
                  if (controller.categorySpecific.containsKey(name)) {
                    Get.snackbar("Error", "Attribute already exists");
                    return;
                  }
                  if (isArray.value) {
                    controller.categorySpecific[name] = <String>[].obs;
                  } else {
                    controller.categorySpecific[name] = controller.newAttributeField();
                  }
                  controller.categorySpecific.refresh();
                  Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
