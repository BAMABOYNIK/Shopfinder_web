import '../../../widgets/product_video_preview_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/product_sharing_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../routes/app_routes.dart';

class ProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const ProductDetailsScreen({Key? key, required this.product})
    : super(key: key);

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _currentImageIndex = 0;
  final PageController _pageController = PageController();
  final firestoreService = FirestoreService();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final allImages = [
      if (product.mainImage != null) product.mainImage!,
      ...?product.galleryImages,
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // Image Gallery App Bar
          _buildImageGalleryAppBar(allImages),

          // Product Content
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Header Section
                _buildProductHeader(product),

                const SizedBox(height: 16),

                // Action Buttons (Edit & Delete)
                _buildActionButtons(product),

                const SizedBox(height: 24),

                // General Attributes Section
                if (product.generalAttributes != null &&
                    product.generalAttributes!.isNotEmpty)
                  _buildGeneralAttributes(product),

                const SizedBox(height: 16),

                // Category Specific Attributes
                if (product.categorySpecificAttributes != null &&
                    product.categorySpecificAttributes!.isNotEmpty)
                  _buildCategoryAttributes(product),

                const SizedBox(height: 16),

                // Product Information
                _buildProductInformation(product),

                const SizedBox(height: 16),

                // Image Gallery Thumbnails
                if (allImages.length > 1) _buildImageThumbnails(allImages),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Image Gallery App Bar with Carousel
  Widget _buildImageGalleryAppBar(List<String> images) {
    return SliverAppBar(
      expandedHeight: 400,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8),
          ],
        ),
        child: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: Colors.black87,
        ),
      ),
      actions: [
        if (widget.product.hasVideo)
          Center(child: ProductVideoPreviewButton(product: widget.product)),
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8),
            ],
          ),
          child: IconButton(
            tooltip: 'Share product',
            onPressed: () => ProductSharingService.shareProduct(context, widget.product),
            icon: const Icon(Icons.share_rounded, size: 20),
            color: Colors.black87,
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background:
            images.isEmpty
                ? _buildNoImagePlaceholder()
                : Stack(
                  children: [
                    // Image Carousel
                    PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) {
                        setState(() {
                          _currentImageIndex = index;
                        });
                      },
                      itemCount: images.length,
                      itemBuilder: (context, index) {
                        return Image.network(
                          images[index].trim(),
                          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                          fit: BoxFit.cover,
                          frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(
                                color: Colors.grey.shade200,
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                          errorBuilder:
                              (_, __, ___) => Container(
                                color: Colors.grey.shade200,
                                child: Icon(
                                  Icons.image_not_supported_rounded,
                                  size: 80,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                        );
                      },
                    ),

                    // Special Item Badge
                    if (widget.product.isSpecialItem == true)
                      Positioned(
                        bottom: 15,
                        left: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.orange.withOpacity(0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.star_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text(
                                "Special",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Image Counter
                    if (images.length > 1)
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "${_currentImageIndex + 1} / ${images.length}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: Colors.grey.shade100,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_rounded,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              "No Image Available",
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Name
          Text(
            product.productName ?? "Product Name",
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.3,
            ),
          ),

          if (product.description != null) ...[
            const SizedBox(height: 8),
            Text(
              product.description!,
              style: const TextStyle(fontSize: 14, color: Colors.black54, height: 1.35),
            ),
          ],
          const SizedBox(height: 12),

          // Product IDs Row
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildInfoChip(
                icon: Icons.qr_code_rounded,
                label: "ID: ${_truncateId(product.productId)}",
                color: const Color(0xFF3B82F6),
              ),
              if (product.categoryId != null)
                _buildInfoChip(
                  icon: Icons.category_rounded,
                  label: "Cat: ${_truncateId(product.categoryId!)}",
                  color: const Color(0xFF8B5CF6),
                ),
              if (product.shopId != null)
                _buildInfoChip(
                  icon: Icons.store_rounded,
                  label: "Shop: ${_truncateId(product.shopId!)}",
                  color: const Color(0xFF10B981),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // Action Buttons (Edit & Delete)
  Widget _buildActionButtons(ProductModel product) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              icon: Icons.edit_rounded,
              label: "Edit Product",
              color: const Color(0xFF3B82F6),
              onTap: () {
                Get.toNamed(AppRoutes.addProduct, arguments: product);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildActionButton(
              icon: Icons.delete_rounded,
              label: "Delete Product",
              color: const Color(0xFFEF4444),
              onTap: () {
                _showDeleteConfirmation(product);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3), width: 2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // General Attributes Section
  Widget _buildGeneralAttributes(ProductModel product) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Theme(
        data: ThemeData().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF3B82F6),
              size: 24,
            ),
          ),
          title: const Text(
            "General Attributes",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          subtitle: Text(
            "${product.generalAttributes!.length} attributes",
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          children: [_buildAttributesGrid(product.generalAttributes!)],
        ),
      ),
    );
  }

  // Category Specific Attributes Section
  Widget _buildCategoryAttributes(ProductModel product) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Theme(
        data: ThemeData().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: Color(0xFF8B5CF6),
              size: 24,
            ),
          ),
          title: const Text(
            "Category Specific",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          subtitle: Text(
            "${product.categorySpecificAttributes!.length} attributes",
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          initiallyExpanded: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          children: [_buildAttributesGrid(product.categorySpecificAttributes!)],
        ),
      ),
    );
  }

  // Attributes Grid
  Widget _buildAttributesGrid(Map<String, dynamic> attributes) {
    return Column(
      children:
          attributes.entries.map((entry) {
            return _buildAttributeItem(
              label: _formatLabel(entry.key),
              value: _formatValue(entry.value),
            );
          }).toList(),
    );
  }

  Widget _buildAttributeItem({required String label, required String value}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  // Product Information
  Widget _buildProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.article_outlined, color: AppColors.primary, size: 24),
              const SizedBox(width: 8),
              const Text(
                "Product Information",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            icon: Icons.inventory_2_outlined,
            label: "Status",
            value: product.isDeleted == true ? "Deleted" : "Active",
            valueColor:
                product.isDeleted == true
                    ? Colors.red.shade700
                    : Colors.green.shade700,
          ),
          const Divider(height: 24),
          _buildInfoRow(
            icon: Icons.star_outline_rounded,
            label: "Special Item",
            value: product.isSpecialItem == true ? "Yes" : "No",
            valueColor:
                product.isSpecialItem == true
                    ? Colors.orange.shade700
                    : Colors.grey.shade700,
          ),
          const Divider(height: 24),
          _buildInfoRow(
            icon: Icons.calendar_today_rounded,
            label: "Created",
            value: _formatDate(product.createdAt),
          ),
          const Divider(height: 24),
          _buildInfoRow(
            icon: Icons.update_rounded,
            label: "Last Updated",
            value: _formatDate(product.updatedAt),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor ?? Colors.black87,
          ),
        ),
      ],
    );
  }

  // Image Thumbnails
  Widget _buildImageThumbnails(List<String> images) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Gallery",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              itemBuilder: (context, index) {
                final isSelected = index == _currentImageIndex;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _currentImageIndex = index;
                    });
                    _pageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: Container(
                    width: 80,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            isSelected
                                ? AppColors.primary
                                : Colors.grey.shade300,
                        width: isSelected ? 3 : 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        images[index].trim(),
                        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                        fit: BoxFit.cover,
                        frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(color: Colors.grey.shade200),
                        errorBuilder:
                            (_, __, ___) => Container(
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.error),
                            ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Delete Confirmation Dialog
  void _showDeleteConfirmation(ProductModel product) {
    Get.defaultDialog(
      title: "Delete Product",
      middleText:
          "Are you sure you want to delete this product?\n\n${product.productName ?? 'This product'} will be permanently removed.",
      textConfirm: "Delete",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      buttonColor: const Color(0xFFEF4444),
      cancelTextColor: Colors.black87,
      barrierDismissible: false,
      onConfirm: () async {
        Navigator.of(context).pop();
        await firestoreService.softDeleteProduct(product.productId);

        Get.snackbar(
          "Deleted",
          "Product has been deleted successfully",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFEF4444),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
        // Navigate back after deletion
      },
    );
  }

  // Helper Methods
  String _truncateId(String id) {
    return id.length > 8 ? "${id.substring(0, 8)}..." : id;
  }

  String _formatLabel(String key) {
    return key
        .split('_')
        .map(
          (word) =>
              word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1),
        )
        .join(' ');
  }

  String _formatValue(dynamic value) {
    if (value == null) return "N/A";
    if (value is bool) return value ? "Yes" : "No";
    if (value is List) return value.join(", ");
    return value.toString();
  }

  String _formatDate(dynamic date) {
    if (date == null) return "Unknown";
    // Implement proper date formatting
    return "Recently";
  }
}
