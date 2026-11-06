import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import 'category_wise_products_controller.dart'; // Assuming this is the correct import for AppColors

class CategoryWiseProductsScreen extends StatelessWidget {
  const CategoryWiseProductsScreen({super.key});

  int _calculateItemCount(
    List<ProductModel> displayProducts,
    List<ProductModel> allProductsInCat,
    bool isSearching,
  ) {
    if (isSearching) {
      return displayProducts.length; // Show all when searching
    }

    // When not searching:
    if (allProductsInCat.length > 10) {
      return 11; // 10 products + 1 "View All" card
    } else {
      return displayProducts.length; // All products (≤10)
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CategoryWiseProductsController>();

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.success,//.withOpacity(0.5),
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${UserGlobal.instance.fullName ?? 'Guest'}!',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: controller.chooseLocation,
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 12,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      Get.find<GlobalLocationService>()
                          .displayLocation
                          .value, // Dynamic location
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 10,
                      color: Colors.white70,
                    ), // Arrow '>'
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Obx(
              () => GestureDetector(
                onTap: controller.toggleSearch,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Icon(
                      !controller.isSearchActive.value
                          ? Icons.search
                          : Icons.search_off_outlined,

                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 10),
            GestureDetector(
              onTap: () => controller.showFilters,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Icon(Icons.tune, color: Colors.blue.shade700),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return _buildShimmerLoading();
          }

          return Stack(
            children: [
              ListView(
                children: [
                  Divider(
                    height: 1,
                    color: AppColors.white.withOpacity(0.5),
                    thickness: 2.5,
                  ),
                  const SizedBox(height: 10),
                  _buildCategoryProductsSections(controller),
                ],
              ),
              if (controller.isSearchActive.value)
                Positioned(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: _buildSearchBar(),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildSearchBar() {
    final controller = Get.find<CategoryWiseProductsController>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: controller.searchController, // ← connect here
          onChanged: (value) {
            // Optional: you can keep this for extra safety
            controller.searchQuery.value = value.trim();
          },
          decoration: InputDecoration(
            hintText: 'Search products...',
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
            suffixIcon: Obx(
              () =>
                  controller.searchQuery.value.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: controller.clearSearch,
                        color: Colors.grey[600],
                      )
                      : Container(
                        margin: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade700,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.tune,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ),
    );
  }

  // Category Products Sections
  // In _buildCategoryProductsSections
  Widget _buildCategoryProductsSections(
    CategoryWiseProductsController controller,
  ) {
    if (controller.displayedCategoryProducts.isEmpty) {
      return _buildEmptyState(controller.searchQuery.value.isNotEmpty);
    }

    return Column(
      children:
          controller.categories.map((category) {
            final allProductsInCat =
                controller.displayedCategoryProducts[category.categoryId] ?? [];

            // When searching → show ALL products
            // When NOT searching → limit to 10 + View All button
            final bool isSearching = controller.searchQuery.value.isNotEmpty;
            final displayProducts =
                isSearching
                    ? allProductsInCat
                    : allProductsInCat.length > 10
                    ? allProductsInCat.take(10).toList()
                    : allProductsInCat;

            if (displayProducts.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    "${category.name} Products",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 250,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: _calculateItemCount(
                      displayProducts,
                      allProductsInCat,
                      isSearching,
                    ),
                    itemBuilder: (context, index) {
                      // Determine if this is the last item and should show "View All"
                      final bool showViewAll =
                          !isSearching &&
                          allProductsInCat.length > 10 &&
                          index ==
                              _calculateItemCount(
                                    displayProducts,
                                    allProductsInCat,
                                    isSearching,
                                  ) -
                                  1;

                      if (showViewAll) {
                        return _buildViewAllCard(category, controller);
                      } else {
                        // Normal product card
                        final productIndex = index;
                        // return _buildProductCard(displayProducts[productIndex]);
                        return ProductCardCompact(
                          product: displayProducts[productIndex],
                        );
                      }
                    },
                  ),
                ),

                const SizedBox(height: 16),
              ],
            );
          }).toList(),
    );
  }

  // Empty State (same as dashboard)
  Widget _buildEmptyState([bool isSearching = false]) {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white38,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            isSearching ? Icons.search_off : Icons.shopping_bag_outlined,
            size: 80,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            isSearching ? 'No results found' : 'No products found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSearching
                ? 'Try searching with different keywords'
                : 'Try adjusting filters',
            style: TextStyle(fontSize: 14, color: Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Shimmer Loading Effect (adapted from dashboard)
  Widget _buildShimmerLoading() {
    return ListView(
      padding: const EdgeInsets.only(top: 16),
      children: [
        // Search Bar Shimmer
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Multiple Category Sections Shimmer
        ...List.generate(3, (index) => _buildCategorySectionShimmer()),
      ],
    );
  }

  Widget _buildViewAllCard(
    CategoryModel category,
    CategoryWiseProductsController controller,
  ) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 150, // Same width as product cards
        margin: const EdgeInsets.only(right: 0),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: InkWell(
          onTap: () {
            final products =
                controller.displayedCategoryProducts[category.categoryId] ?? [];

            Get.toNamed(
              AppRoutes.customerCategoryProductsFull,
              // ← Must be a String like '/category-products-full'
              arguments: {
                'categoryId': category.categoryId ?? 'unknown',
                'categoryName': category.name ?? 'Products',
                'products': products,
              },
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.blue,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'View All',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${category.name} Products',
                style: TextStyle(fontSize: 10, color: Colors.grey[700]),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySectionShimmer() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 24,
              width: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 4,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
