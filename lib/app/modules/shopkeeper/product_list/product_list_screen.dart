import 'package:shopfinder/app/widgets/stable_network_image.dart';
import '../../../widgets/product_video_preview_button.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_list/product_list_controller.dart';
import 'package:shopfinder/app/routes/app_routes.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../data/models/product_model.dart';

import '../collections/widgets/collection_circle_item.dart';
import '../product_details_screen/product_details_screen.dart'; // Import FirestoreService for getAllCategories

class ProductListScreen extends StatelessWidget {
  final ProductListController controller = Get.find<ProductListController>();

  ProductListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text("My Products"),
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: 'Manage collections',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openCollectionManagement(),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterBottomSheet(context),
          ),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: Obx(
              () => TextField(
                controller: controller.searchController, // This is the key!
                onChanged: (value) {
                  // Optional: No need to manually set searchQuery here
                  // Because listener in controller already does it
                },
                decoration: InputDecoration(
                  hintText: 'Search by name or ID',
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon:
                      controller.searchQuery.value.isNotEmpty
                          ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              controller.searchController
                                  .clear(); // Clears text visually
                              controller.searchQuery.value = ''; // Clears logic
                              controller.applyFilters(); // Refreshes list
                              // Everything syncs perfectly!
                            },
                          )
                          : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 2,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  filled: true,
                  fillColor: AppColors.white,
                ),
              ),
            ),
          ),
          Obx(() => _buildCollectionNavigator(context)),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refreshData,
              child: Obx(() {
                if (controller.hasError.value) {
                  return GestureDetector(
                    onTap: controller.loadProducts,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 60,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Failed to load products',
                            style: TextStyle(fontSize: 18, color: Colors.red),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              controller.errorMessage.value,
                              style: TextStyle(color: Colors.grey.shade600),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const Text(
                            'Tap to retry',
                            style: TextStyle(color: Colors.blue),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (controller.isLoading.value &&
                    controller.filteredProducts.isEmpty) {
                  return _buildShimmerList(size);
                }

                if (controller.filteredProducts.isEmpty) {
                  if (controller.products.isNotEmpty) {
                    return const Center(
                      child: Text(
                        'No matching products found',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    );
                  } else {
                    return _buildEmptyState(size);
                  }
                }

                return ListView.builder(
                  padding: EdgeInsets.all(size.width * 0.04),
                  itemCount: controller.filteredProducts.length,
                  itemBuilder: (ctx, i) {
                    final prod = controller.filteredProducts[i];

                    final bool isSpecial = prod.isSpecialItem == true;

                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      elevation: 1,
                      child: Stack(
                        children: [
                          ListTile(
                            onTap: () {
                              Get.to(ProductDetailsScreen(product: prod));
                            },
                            contentPadding: EdgeInsets.fromLTRB(
                              size.width * 0.04,
                              size.width * 0.04,
                              size.width * 0.04,
                              size.width * 0.04,
                            ),
                            leading: CircleAvatar(
                              radius: size.width * 0.075,
                              backgroundColor: Colors.grey.shade100,
                              child: ClipOval(
                                child: CachedNetworkImage(
                                  imageUrl: prod.mainImage ?? '',
                                  width: size.width * 0.15,
                                  height: size.width * 0.15,
                                  fit: BoxFit.cover,
                                  placeholder:
                                      (context, url) => Icon(
                                        Icons.category_outlined,
                                        size: 28,
                                        color: Colors.grey.shade600,
                                      ),
                                  errorWidget:
                                      (context, url, error) => Icon(
                                        Icons.category_outlined,
                                        size: 28,
                                        color: Colors.grey.shade600,
                                      ),
                                ),
                              ),
                            ),
                            title: Text(
                              prod.productName ?? 'Unnamed Product',
                              style: TextStyle(
                                fontSize: size.width * 0.04,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (prod.description != null) ...[
                                  Text(
                                    prod.description!,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  ),
                                  const SizedBox(height: 2),
                                ],
                                Text(
                                  "₹${prod.generalAttributes?['sellingPrice'] ?? '0'}",
                                  style: TextStyle(
                                    fontSize: size.width * 0.04,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  "ID: ${prod.productId ?? ''}",
                                  style: TextStyle(
                                    fontSize: size.width * 0.032,
                                    color: Colors.grey.shade600,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                if (prod.hasVideo) ...[
                                  const SizedBox(height: 5),
                                  Align(alignment: Alignment.centerLeft,
                                    child: ProductVideoPreviewButton(product: prod)),
                                ],
                                if (controller.getCollectionPath(prod).isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    controller.getCollectionPath(prod),
                                    style: TextStyle(
                                      fontSize: size.width * 0.03,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            trailing: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Chip(
                                  labelPadding: EdgeInsets.zero,
                                  side: BorderSide(
                                    color: Colors.grey.withOpacity(0.5),
                                  ),
                                  backgroundColor:
                                      (prod.generalAttributes?['inStock'] == true)
                                          ? Colors.green.withOpacity(0.12)
                                          : Colors.red.withOpacity(0.12),
                                  label: Text(
                                    prod.generalAttributes?['inStock'] == true
                                        ? "In Stock"
                                        : "Out of Stock",
                                    style: TextStyle(
                                      fontSize: size.width * 0.026,
                                      color: prod.generalAttributes?['inStock'] == true
                                          ? Colors.green.shade700
                                          : Colors.red.shade700,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (controller.selectedCollectionId.value.isEmpty)
                                  InkWell(
                                    onTap: () =>
                                        _showAssignCollectionSheet(context, prod),
                                    borderRadius: BorderRadius.circular(20),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      child: Icon(
                                        Icons.create_new_folder_outlined,
                                        size: 19,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (isSpecial)
                            Positioned(
                              left: 0,
                              top: 10,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Icon(
                                  Icons.star,
                                  size: 18,
                                  color: Colors.amber,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionNavigator(BuildContext context) {
    final roots = controller.rootCollections;
    final subs = controller.filteredSubCollections;
    final thirds = controller.filteredThirdCollections;
    final root = controller.selectedRootCollection;
    final sub = controller.selectedSubCollection;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _collectionStrip(
            items: roots,
            selectedId: controller.selectedCollectionId.value,
            size: 54,
            includeAll: true,
            onAll: () => controller.selectCollectionFilter(null),
            onSelect: (id) => controller.selectCollectionFilter(id),
          ),
          if (root != null) ...[
            _collectionStrip(
              items: subs,
              selectedId: controller.selectedSubCollectionId.value,
              size: 48,
              onSelect: (id) => controller.selectSubCollectionFilter(id),
            ),
          ],
          if (sub != null) ...[
            _collectionStrip(
              items: thirds,
              selectedId: controller.selectedThirdCollectionId.value,
              size: 44,
              onSelect: (id) => controller.selectThirdCollectionFilter(id),
            ),
          ],
          const SizedBox(height: 3),
          Text(
            controller.selectedCollectionId.value.isEmpty
                ? 'All products • manage collection structure from Settings'
                : 'Showing ${controller.selectedCollectionPath}',
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _collectionStrip({
    required List<dynamic> items,
    required String selectedId,
    required double size,
    required ValueChanged<String> onSelect,
    bool includeAll = false,
    VoidCallback? onAll,
  }) {
    final leadingCount = includeAll ? 1 : 0;
    return SizedBox(
      height: size + 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length + leadingCount,
        separatorBuilder: (_, __) => const SizedBox(width: 2),
        itemBuilder: (_, index) {
          if (includeAll && index == 0) {
            return CollectionCircleItem(
              label: 'All',
              icon: Icons.apps_rounded,
              selected: selectedId.isEmpty,
              onTap: onAll ?? () {},
              size: size,
            );
          }

          final item = items[index - leadingCount];
          return CollectionCircleItem(
            label: item.name,
            selected: selectedId == item.collectionId,
            onTap: () => onSelect(item.collectionId),
            size: size,
          );
        },
      ),
    );
  }

  Future<void> _openCollectionManagement({
    String? selectedCollectionId,
    String? selectedSubCollectionId,
  }) async {
    await Get.toNamed(
      AppRoutes.collectionManagement,
      arguments: {
        if (selectedCollectionId != null && selectedCollectionId.isNotEmpty)
          'selectedCollectionId': selectedCollectionId,
        if (selectedSubCollectionId != null &&
            selectedSubCollectionId.isNotEmpty)
          'selectedSubCollectionId': selectedSubCollectionId,
      },
    );
    await controller.refreshCollections();
  }

  Future<void> _showAssignCollectionSheet(
    BuildContext context,
    ProductModel product,
  ) async {
    var rootId = product.collectionId ?? '';
    var subId = product.subCollectionId ?? '';
    var thirdId = product.thirdCollectionId ?? '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final roots = controller.rootCollections;
            if (rootId.isNotEmpty &&
                !roots.any((item) => item.collectionId == rootId)) {
              rootId = '';
              subId = '';
              thirdId = '';
            }
            final subs = rootId.isEmpty
                ? <dynamic>[]
                : controller.shopCollections
                    .where((item) => item.parentCollectionId == rootId)
                    .toList();
            final thirds = subId.isEmpty
                ? <dynamic>[]
                : controller.shopCollections
                    .where((item) => item.parentCollectionId == subId)
                    .toList();

            if (!subs.any((item) => item.collectionId == subId)) {
              subId = '';
              thirdId = '';
            }
            if (!thirds.any((item) => item.collectionId == thirdId)) {
              thirdId = '';
            }

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  4,
                  18,
                  18 + MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add ${product.productName ?? 'product'} to collection',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: rootId,
                      decoration: const InputDecoration(
                        labelText: 'Collection',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All / no collection'),
                        ),
                        ...roots.map((item) => DropdownMenuItem(
                              value: item.collectionId,
                              child: Text(item.name),
                            )),
                      ],
                      onChanged: (value) => setState(() {
                        rootId = value ?? '';
                        subId = '';
                        thirdId = '';
                      }),
                    ),
                    if (rootId.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: subId,
                        decoration: const InputDecoration(
                          labelText: 'Inside selected collection',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Use selected collection'),
                          ),
                          ...subs.map((item) => DropdownMenuItem(
                                value: item.collectionId,
                                child: Text(item.name),
                              )),
                        ],
                        onChanged: (value) => setState(() {
                          subId = value ?? '';
                          thirdId = '';
                        }),
                      ),
                    ],
                    if (subId.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: thirdId,
                        decoration: const InputDecoration(
                          labelText: 'Inside selected collection',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Use selected collection'),
                          ),
                          ...thirds.map((item) => DropdownMenuItem(
                                value: item.collectionId,
                                child: Text(item.name),
                              )),
                        ],
                        onChanged: (value) =>
                            setState(() => thirdId = value ?? ''),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetContext);
                          await controller.assignProductToCollection(
                            product: product,
                            collectionId: rootId,
                            subCollectionId: subId,
                            thirdCollectionId: thirdId,
                          );
                        },
                        icon: const Icon(Icons.create_new_folder_outlined),
                        label: const Text('Save collection'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (ctx) => Container(
            padding: const EdgeInsets.all(20),
            child: Obx(
              () => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 0),
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: const Text(
                      "Filters",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Category Filter
                  const Text(
                    "Category",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value:
                        controller.selectedCategoryId.value.isEmpty
                            ? null
                            : controller.selectedCategoryId.value,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    hint: const Text("All Categories"),
                    isExpanded: false,
                    items: [
                      const DropdownMenuItem<String>(
                        value: "",
                        child: Text("All Categories"),
                      ),
                      ...controller.shopCategories
                          .map<DropdownMenuItem<String>>((cat) {
                            return DropdownMenuItem<String>(
                              value: cat['categoryId'] as String,
                              child: Text(
                                cat['categoryName']?.toString() ??
                                    'Unnamed Category',
                                style: const TextStyle(fontSize: 14),
                              ),
                            );
                          })
                          .toList(),
                    ],
                    onChanged: (String? val) {
                      controller.selectedCategoryId.value = val ?? '';
                    },
                  ),

                  const SizedBox(height: 20),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightPrimary.withOpacity(.55),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.account_tree_outlined, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Use the collection circles above the product list to filter by collection and sub-collection.',
                            style: TextStyle(fontSize: 13, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Special Items Only
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Special Items Only"),
                    value: controller.showSpecialOnly.value,
                    onChanged: (val) => controller.showSpecialOnly.value = val,
                  ),

                  const SizedBox(height: 20),

                  // Apply Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        controller.applyFilters(); // Re-apply
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Apply Filters",
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildEmptyState(Size size) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            "No products yet",
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            "+ add your first product",
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerList(Size size) {
    return ListView.builder(
      padding: EdgeInsets.all(size.width * 0.04),
      itemCount: 8,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            elevation: 2,
            margin: EdgeInsets.only(bottom: size.height * 0.018),
            child: ListTile(
              contentPadding: EdgeInsets.fromLTRB(
                size.width * 0.04,
                size.width * 0.04,
                size.width * 0.04,
                size.width * 0.04,
              ),
              leading: CircleAvatar(
                radius: size.width * 0.075,
                backgroundColor: Colors.grey.shade400,
              ),
              title: Row(
                children: [
                  Container(
                    width: size.width * 0.45,
                    height: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: size.width * 0.25,
                    height: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: size.width * 0.35,
                    height: 14,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
