import 'package:shopfinder/app/config/app_branding.dart';


/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';
import 'package:shopfinder/app/utils/app_constants.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: true,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shop Logo
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.grey.shade100,
                  child:
                      shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                          ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: shop.shopLogo!,
                              fit: BoxFit.cover,
                              width: 64,
                              height: 64,
                              placeholder:
                                  (_, __) => const Icon(
                                    Icons.store_rounded,
                                    size: 36,
                                    color: Colors.grey,
                                  ),
                              errorWidget:
                                  (_, __, ___) => const Icon(
                                    Icons.store_rounded,
                                    size: 36,
                                    color: Colors.grey,
                                  ),
                            ),
                          )
                          : const Icon(
                            Icons.store_rounded,
                            size: 36,
                            color: Colors.grey,
                          ),
                ),

                const SizedBox(width: 16),

                // Shop Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? "Shop Name",
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (shop.shopVerified ?? false)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified,
                                size: 18,
                                color: Colors.blue.shade600,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 4),

                      // Address
                      if (shop.address != null && shop.address!.isNotEmpty)
                        Text(
                          formatShopAddressCompact(shop.address),
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.grey.shade700,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                " Related Products in this shop",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
                  snapshot.data!
                      .where(
                        (p) =>
                            p.productId != excludeProductId &&
                            !(p.isDeleted ?? false),
                      )
                      .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Text(
            "Similar products nearby",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = product.generalAttributes ?? {};
    final categorySpecific = product.categorySpecificAttributes ?? {};
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300, width: 0.8),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            Divider(height: 1, thickness: 0.5, color: Colors.grey.shade300),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final sellingPrice =
        product.generalAttributes?['sellingPrice'] as num? ?? 0;
    final mrp = product.generalAttributes?['mrp'] as num? ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final brand = product.generalAttributes?["brand"] ?? 'Brand';

    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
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
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.3,
            ),
          ),

          const SizedBox(height: 10),
          // Brand + Verified Badge (fixed position)
          Row(
            children: [
              Text(
                (brand.toString().isNotEmpty) ? brand : AppBranding.name,
                style: TextStyle(
                  fontSize: (brand.toString().isNotEmpty) ? 16 : 12,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.verified,
                size: 16,
                color:
                    (brand.toString().isNotEmpty)
                        ? Colors.blue[600]
                        : Colors.grey,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  children: [
                    Text(
                      '₹$mrp',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (discountPercentage > 0)
                      Text(
                        '$discountPercentage% off',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
    CustomerProductDetailsController controller,
    BuildContext context,
  ) {
    final images = controller.allImages;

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
      flexibleSpace: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.transparent, width: 10),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(10),
            bottom: Radius.circular(10),
          ),
          child: FlexibleSpaceBar(
            background:
                images.isEmpty
                    ? _buildNoImagePlaceholder()
                    : Stack(
                      children: [
                        // Image Carousel
                        PageView.builder(
                          controller: controller.pageController,
                          onPageChanged: controller.updateCurrentImageIndex,
                          itemCount: images.length,
                          itemBuilder: (context, index) {
                            return CachedNetworkImage(
                              imageUrl: images[index],
                              fit: BoxFit.cover,
                              placeholder:
                                  (_, __) => Container(
                                    color: Colors.grey.shade200,
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                              errorWidget:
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

                        // Premium Badge
                        if (product.isPremium)
                          Positioned(
                            bottom: 25,
                            left: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFD700),
                                    Color(0xFFFFA500),
                                  ],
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
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    "Premium",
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
                        Positioned(
                          bottom: 30,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  product.generalAttributes?['inStock'] == true
                                      ? Colors.green.shade500
                                      : Colors.red.shade500,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (product.generalAttributes?['inStock'] ==
                                                  true
                                              ? Colors.green
                                              : Colors.red)
                                          .withOpacity(0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.1,
                              ),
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
                              child: Obx(
                                () => Text(
                                  "${controller.currentImageIndex.value + 1} / ${images.length}",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
          ),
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

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: CircleAvatar(radius: 28, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/


/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFD), _page],
        ),
      ),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp.toString()) ?? 0;
    final brand = (product.generalAttributes?['brand'] ?? AppBranding.name)
        .toString()
        .trim();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: _blue,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '₹$mrp',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
              if (discountPercentage > 0) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 420,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _navy,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: _navy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: _navy.withOpacity(0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: images.isEmpty
              ? _buildNoImagePlaceholder()
              : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.updateCurrentImageIndex,
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return ColoredBox(
                    color: Colors.white,
                    child: CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF3F5FA),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _blue,
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => ColoredBox(
                        color: const Color(0xFFF3F5FA),
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          size: 72,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x660B1736),
                        ],
                        stops: [0.0, 0.68, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              if (product.isPremium)
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_gold, Color(0xFFF0C56E)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withOpacity(0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'SPECIAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: inStock
                        ? const Color(0xFF168447)
                        : const Color(0xFFC43D4B),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    inStock ? 'IN STOCK' : 'OUT OF STOCK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  top: 70,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.16),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Obx(
                          () => Text(
                        '${controller.currentImageIndex.value + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: const Color(0xFFF3F5FA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
*/

/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFD), _page],
        ),
      ),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return 'Address not available';

    if (address is String) {
      final value = address.trim();
      return value.isEmpty ? 'Address not available' : value;
    }

    final parts = <String>[];

    void addPart(dynamic value) {
      if (value == null) return;
      final text = value.toString().trim();
      if (text.isNotEmpty && !parts.contains(text)) {
        parts.add(text);
      }
    }

    if (address is Map) {
      for (final key in const [
        'houseNumber',
        'building',
        'addressLine1',
        'addressLine2',
        'street',
        'area',
        'locality',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ]) {
        addPart(address[key]);
      }
    } else if (address is Iterable) {
      for (final value in address) {
        addPart(value);
      }
    } else {
      addPart(address);
    }

    return parts.isEmpty ? 'Address not available' : parts.join(', ');
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp.toString()) ?? 0;
    final brand = (product.generalAttributes?['brand'] ?? AppBranding.name)
        .toString()
        .trim();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: _blue,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '₹$mrp',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
              if (discountPercentage > 0) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 420,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _navy,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: _navy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: _navy.withOpacity(0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: images.isEmpty
              ? _buildNoImagePlaceholder()
              : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.updateCurrentImageIndex,
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return ColoredBox(
                    color: Colors.white,
                    child: CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF3F5FA),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _blue,
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => ColoredBox(
                        color: const Color(0xFFF3F5FA),
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          size: 72,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x660B1736),
                        ],
                        stops: [0.0, 0.68, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              if (product.isPremium)
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_gold, Color(0xFFF0C56E)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withOpacity(0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'SPECIAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: inStock
                        ? const Color(0xFF168447)
                        : const Color(0xFFC43D4B),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    inStock ? 'IN STOCK' : 'OUT OF STOCK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  top: 70,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.16),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Obx(
                          () => Text(
                        '${controller.currentImageIndex.value + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: const Color(0xFFF3F5FA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  ProductModel get product => widget.product;

  int _selectedDetailsTab = 0;
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildImageGalleryAppBar(_controller, context),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabbedProductInformation(product),
                const SizedBox(height: 4),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  FutureBuilder<ShopModel?>(
                    future: FirestoreService().getShop(product.shopId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShopHeaderShimmer();
                      }
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const SizedBox.shrink();
                      }
                      return _buildShopHeader(snapshot.data!);
                    },
                  ),
                const SizedBox(height: 10),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  _buildShopProductsSection(
                    product.shopId!,
                    product.productId,
                  ),
                const SizedBox(height: 24),
                if (product.categoryId != null &&
                    product.categoryId!.isNotEmpty &&
                    product.shopId != null &&
                    product.shopId!.isNotEmpty)
                  _buildNearbyProductsSection(product),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F8),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _buildDetailsTabButton(
                  index: 0,
                  label: 'Overview',
                  icon: Icons.subject_rounded,
                ),
                _buildDetailsTabButton(
                  index: 1,
                  label: 'Product details',
                  icon: Icons.tune_rounded,
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1,
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(_selectedDetailsTab),
              child: _selectedDetailsTab == 0
                  ? _buildOverviewTab(product)
                  : _buildSpecificationsTab(product),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedDetailsTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab != index) {
              setState(() => _selectedDetailsTab = index);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _navy.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _muted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _muted,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                brand,
                style: const TextStyle(
                  color: _blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /*Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      general.remove(key);
      categorySpecific.remove(key);
    }

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (general.isNotEmpty)
            AttributeSection(
              title: 'General Details',
              attributes: general,
            ),
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: 'Product Details & Material',
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }*/
  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    // Merge both maps into one
    final merged = <String, dynamic>{
      ...general,
      ...categorySpecific,
    };

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      merged.remove(key);
    }

    if (merged.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AttributeSection(
            title: 'General Details',
            attributes: merged,
          ),
        ],
      ),
    );
  }


  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 490,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _ink,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: kToolbarHeight),
              child: images.isEmpty
                  ? _buildNoImagePlaceholder()
                  : Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          controller: controller.pageController,
                          onPageChanged:
                          controller.updateCurrentImageIndex,
                          itemCount: images.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(
                                44,
                                18,
                                44,
                                12,
                              ),
                              child: CachedNetworkImage(
                                imageUrl: images[index],
                                fit: BoxFit.contain,
                                placeholder: (_, __) => const Center(
                                  child: CircularProgressIndicator(
                                    color: _blue,
                                    strokeWidth: 2.4,
                                  ),
                                ),
                                errorWidget: (_, __, ___) => Center(
                                  child: Icon(
                                    Icons.image_not_supported_rounded,
                                    size: 66,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        if (product.isPremium)
                          Positioned(
                            left: 16,
                            top: 12,
                            child: _buildGalleryBadge(
                              label: 'SPECIAL',
                              color: _gold,
                              icon: Icons.auto_awesome_rounded,
                            ),
                          ),
                        Positioned(
                          right: 16,
                          top: 12,
                          child: _buildGalleryBadge(
                            label: inStock ? 'IN STOCK' : 'OUT OF STOCK',
                            color: inStock
                                ? const Color(0xFF168447)
                                : const Color(0xFFC43D4B),
                          ),
                        ),
                        if (images.length > 1)
                          Positioned(
                            right: 16,
                            bottom: 10,
                            child: Obx(
                                  () => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _navy.withOpacity(0.88),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${controller.currentImageIndex.value + 1} / ${images.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (images.length > 1)
                    Container(
                      height: 86,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFF0F2F6)),
                        ),
                      ),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: images.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          return Obx(() {
                            final selected =
                                controller.currentImageIndex.value ==
                                    index;
                            return InkWell(
                              borderRadius: BorderRadius.circular(13),
                              onTap: () {
                                if (controller
                                    .pageController.hasClients) {
                                  controller.pageController.animateToPage(
                                    index,
                                    duration: const Duration(
                                      milliseconds: 320,
                                    ),
                                    curve: Curves.easeOutCubic,
                                  );
                                }
                                controller.updateCurrentImageIndex(index);
                              },
                              child: AnimatedContainer(
                                duration:
                                const Duration(milliseconds: 200),
                                width: 64,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: selected ? _blue : _line,
                                    width: selected ? 2 : 1,
                                  ),
                                  boxShadow: selected
                                      ? [
                                    BoxShadow(
                                      color:
                                      _blue.withOpacity(0.14),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                      : null,
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                  BorderRadius.circular(9),
                                  child: CachedNetworkImage(
                                    imageUrl: images[index],
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) =>
                                    const ColoredBox(
                                      color: Color(0xFFF3F5FA),
                                    ),
                                    errorWidget: (_, __, ___) =>
                                    const ColoredBox(
                                      color: Color(0xFFF3F5FA),
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        color: _muted,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryBadge({
    required String label,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.22),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 13),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

/*

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  ProductModel get product => widget.product;

  int _selectedDetailsTab = 0;
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildImageGalleryAppBar(_controller, context),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabbedProductInformation(product),
                const SizedBox(height: 4),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  FutureBuilder<ShopModel?>(
                    future: FirestoreService().getShop(product.shopId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShopHeaderShimmer();
                      }
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const SizedBox.shrink();
                      }
                      return _buildShopHeader(snapshot.data!);
                    },
                  ),
                const SizedBox(height: 10),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  _buildShopProductsSection(
                    product.shopId!,
                    product.productId,
                  ),
                const SizedBox(height: 24),
                if (product.categoryId != null &&
                    product.categoryId!.isNotEmpty &&
                    product.shopId != null &&
                    product.shopId!.isNotEmpty)
                  _buildNearbyProductsSection(product),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F8),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
            ),
            child: Row(
              children: [
                _buildDetailsTabButton(
                  index: 0,
                  label: 'Overview',
                  icon: Icons.subject_rounded,
                ),
                _buildDetailsTabButton(
                  index: 1,
                  label: 'Product details',
                  icon: Icons.tune_rounded,
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1,
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(_selectedDetailsTab),
              child: _selectedDetailsTab == 0
                  ? _buildOverviewTab(product)
                  : _buildSpecificationsTab(product),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedDetailsTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab != index) {
              setState(() => _selectedDetailsTab = index);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _navy.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _muted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _muted,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                brand,
                style: const TextStyle(
                  color: _blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    final details = _mergeAndOrderProductDetails(general, categorySpecific);

    if (details.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: details.entries.toList().asMap().entries.map((indexed) {
          final entry = indexed.value;
          final isLast = indexed.key == details.length - 1;
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : const Border(
                bottom: BorderSide(color: Color(0xFFF0F2F6)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 118,
                  child: Text(
                    _formatAttributeLabel(entry.key),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _formatAttributeValue(entry.value),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Map<String, dynamic> _mergeAndOrderProductDetails(
      Map<String, dynamic> general,
      Map<String, dynamic> categorySpecific,
      ) {
    final sourceEntries = <MapEntry<String, dynamic>>[
      ...general.entries,
      ...categorySpecific.entries,
    ];
    const hiddenKeys = {
      'sellingprice',
      'mrp',
      'description',
      'productdescription',
    };

    MapEntry<String, dynamic>? shelfLife;
    for (final entry in sourceEntries) {
      final normalized = _normalizeAttributeKey(entry.key);
      if (normalized == 'shelflife' && _hasAttributeValue(entry.value)) {
        shelfLife = entry;
      }
    }

    final ordered = <String, dynamic>{};
    var shelfLifeAdded = false;
    for (final entry in sourceEntries) {
      final normalized = _normalizeAttributeKey(entry.key);
      if (hiddenKeys.contains(normalized) ||
          normalized == 'shelflife' ||
          !_hasAttributeValue(entry.value)) {
        continue;
      }

      ordered[entry.key] = entry.value;
      if (!shelfLifeAdded &&
          shelfLife != null &&
          normalized.contains('weight')) {
        ordered[shelfLife.key] = shelfLife.value;
        shelfLifeAdded = true;
      }
    }

    if (!shelfLifeAdded && shelfLife != null) {
      ordered[shelfLife.key] = shelfLife.value;
    }
    return ordered;
  }

  String _normalizeAttributeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _hasAttributeValue(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is Iterable) return value.isNotEmpty;
    if (value is Map) return value.isNotEmpty;
    return true;
  }

  String _formatAttributeLabel(String key) {
    final spaced = key
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .trim();
    if (spaced.isEmpty) return key;
    return spaced
        .split(RegExp(r'\s+'))
        .map(
          (word) => word.isEmpty
          ? word
          : '${word[0].toUpperCase()}${word.substring(1)}',
    )
        .join(' ');
  }

  String _formatAttributeValue(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is Iterable) {
      return value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.values.map((item) => item.toString()).join(', ');
    }
    return value.toString();
  }

  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final mediaQuery = MediaQuery.of(context);
    final imageWidth = mediaQuery.size.width * (408 / 540);
    final imageHeight = imageWidth / (408 / 241);
    final thumbnailStripHeight = images.length > 1 ? 72.0 : 0.0;
    final galleryHeight =
        mediaQuery.padding.top + imageHeight + thumbnailStripHeight + 16;

    return SliverAppBar(
      expandedHeight: galleryHeight,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: images.isEmpty
                ? _buildNoImagePlaceholder()
                : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    onPageChanged:
                    controller.updateCurrentImageIndex,
                    itemCount: images.length,
                    itemBuilder: (context, index) {
                      return Center(
                        child: SizedBox(
                          width: imageWidth,
                          height: imageHeight,
                          child: CachedNetworkImage(
                            imageUrl: images[index],
                            fit: BoxFit.contain,
                            placeholder: (_, __) => const Center(
                              child: CircularProgressIndicator(
                                color: _blue,
                                strokeWidth: 2.4,
                              ),
                            ),
                            errorWidget: (_, __, ___) => Center(
                              child: Icon(
                                Icons.image_not_supported_rounded,
                                size: 66,
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (images.length > 1)
                  Container(
                    height: thumbnailStripHeight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFF0F2F6)),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: images.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        return Obx(() {
                          final selected =
                              controller.currentImageIndex.value ==
                                  index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () {
                              if (controller
                                  .pageController.hasClients) {
                                controller.pageController.animateToPage(
                                  index,
                                  duration: const Duration(
                                    milliseconds: 320,
                                  ),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                              controller.updateCurrentImageIndex(index);
                            },
                            child: AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 200),
                              width: 56,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: selected ? _blue : _line,
                                  width: selected ? 2 : 1,
                                ),
                                boxShadow: selected
                                    ? [
                                  BoxShadow(
                                    color:
                                    _blue.withOpacity(0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius:
                                BorderRadius.circular(9),
                                child: CachedNetworkImage(
                                  imageUrl: images[index],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) =>
                                  const ColoredBox(
                                    color: Color(0xFFF3F5FA),
                                  ),
                                  errorWidget: (_, __, ___) =>
                                  const ColoredBox(
                                    color: Color(0xFFF3F5FA),
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      color: _muted,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

// lib/app/modules/product_details/customer_product_details_screen.dart





/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  // Palette aligned with the shop-details screen (AppColors.appBackgroundGradient,
  // white cards, grey borders, black87 text, blue.shade600 accent, green for savings).
  static final Color _shadow = Colors.black;
  static const Color _ink = Colors.black87;
  static final Color _muted = Colors.grey.shade700;
  static final Color _mutedLight = Colors.grey.shade600;
  static final Color _blue = Colors.blue.shade600;
  static final Color _accent = Colors.blue.shade600;
  static final Color _line = Colors.grey.shade300;
  static final Color _lineLight = Colors.grey.shade200;
  static final Color _chipBg = Colors.grey.shade100;

  ProductModel get product => widget.product;

  final ValueNotifier<int> _selectedDetailsTab = ValueNotifier<int>(0);
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    _selectedDetailsTab.dispose();
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: true,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildImageGalleryAppBar(_controller, context),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTabbedProductInformation(product),
                    const SizedBox(height: 4),
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }
                          return _buildShopHeader(snapshot.data!);
                        },
                      ),
                    const SizedBox(height: 10),
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),
                    const SizedBox(height: 24),
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty &&
                        product.shopId != null &&
                        product.shopId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line, width: 1),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: _chipBg,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Icon(
                        Icons.storefront_rounded,
                        color: _mutedLight,
                        size: 30,
                      ),
                      errorWidget: (_, __, ___) => Icon(
                        Icons.storefront_rounded,
                        color: _mutedLight,
                        size: 30,
                      ),
                    )
                        : Icon(
                      Icons.storefront_rounded,
                      color: _mutedLight,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          if (isVerified)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _mutedLight,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 13.5,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: _mutedLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 0, 1, 5),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _selectedDetailsTab,
        builder: (context, selectedTab, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _chipBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(9),
                  ),
                ),
                child: Row(
                  children: [
                    _buildDetailsTabButton(
                      selectedTab: selectedTab,
                      index: 0,
                      label: 'Overview',
                      icon: Icons.subject_rounded,
                    ),
                    _buildDetailsTabButton(
                      selectedTab: selectedTab,
                      index: 1,
                      label: 'Product details',
                      icon: Icons.tune_rounded,
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      axisAlignment: -1,
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey<int>(selectedTab),
                  child: selectedTab == 0
                      ? _buildOverviewTab(product)
                      : _buildSpecificationsTab(product),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int selectedTab,
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = selectedTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab.value != index) {
              _selectedDetailsTab.value = index;
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _shadow.withOpacity(0.07),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _mutedLight),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _mutedLight,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Row(
              children: [
                Text(
                  brand,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.verified, size: 16, color: _blue),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 22,
                  height: 1,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: TextStyle(
                    color: _mutedLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Text(
                  '$discountPercentage% off',
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _mutedLight,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    // Merge both maps into one
    final merged = <String, dynamic>{
      ...general,
      ...categorySpecific,
    };

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      merged.remove(key);
    }

    if (merged.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _mutedLight, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AttributeSection(
            title: 'General Details',
            attributes: merged,
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _mergeAndOrderProductDetails(
      Map<String, dynamic> general,
      Map<String, dynamic> categorySpecific,
      ) {
    final sourceEntries = <MapEntry<String, dynamic>>[
      ...general.entries,
      ...categorySpecific.entries,
    ];
    const hiddenKeys = {'sellingprice', 'mrp', 'description'};

    MapEntry<String, dynamic>? shelfLife;
    for (final entry in sourceEntries) {
      final canonicalKey = _canonicalAttributeKey(entry.key);
      if (canonicalKey == 'shelflife' && _hasAttributeValue(entry.value)) {
        shelfLife = entry;
      }
    }

    final ordered = <String, dynamic>{};
    final seenKeys = <String>{};
    var shelfLifeAdded = false;
    for (final entry in sourceEntries) {
      final canonicalKey = _canonicalAttributeKey(entry.key);
      if (hiddenKeys.contains(canonicalKey) ||
          canonicalKey == 'shelflife' ||
          seenKeys.contains(canonicalKey) ||
          !_hasAttributeValue(entry.value)) {
        continue;
      }

      seenKeys.add(canonicalKey);
      ordered[entry.key] = entry.value;
      if (!shelfLifeAdded &&
          shelfLife != null &&
          canonicalKey.contains('weight')) {
        ordered[shelfLife.key] = shelfLife.value;
        seenKeys.add('shelflife');
        shelfLifeAdded = true;
      }
    }

    if (!shelfLifeAdded && shelfLife != null) {
      ordered[shelfLife.key] = shelfLife.value;
    }
    return ordered;
  }

  String _canonicalAttributeKey(String key) {
    var normalized = _normalizeAttributeKey(key);
    for (final prefix in const ['product', 'general']) {
      if (normalized.startsWith(prefix) && normalized.length > prefix.length) {
        normalized = normalized.substring(prefix.length);
        break;
      }
    }
    return normalized;
  }

  String _normalizeAttributeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _hasAttributeValue(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is Iterable) return value.isNotEmpty;
    if (value is Map) return value.isNotEmpty;
    return true;
  }

  String _formatAttributeLabel(String key) {
    final spaced = key
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .trim();
    if (spaced.isEmpty) return key;
    return spaced
        .split(RegExp(r'\s+'))
        .map(
          (word) => word.isEmpty
          ? word
          : '${word[0].toUpperCase()}${word.substring(1)}',
    )
        .join(' ');
  }

  String _formatAttributeValue(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is Iterable) {
      return value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.values.map((item) => item.toString()).join(', ');
    }
    return value.toString();
  }

  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    // The image now fills the entire width/height of this box via
    // BoxFit.contain, so its edges touch the box on whichever axis
    // matches its own orientation (landscape photo -> left/right edges
    // touch, portrait photo -> top/bottom edges touch), without altering
    // the image's own aspect ratio. Making this box taller extends the
    // gallery further down, right up to the tab card below it.
    final imageBoxHeight = 270;//screenWidth * 1.0;
    final thumbnailStripHeight = images.length > 1 ? 72.0 : 0.0;
    final galleryHeight =
        mediaQuery.padding.top + imageBoxHeight + thumbnailStripHeight;

    return SliverAppBar(
      expandedHeight: galleryHeight,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: _shadow.withOpacity(0.2), blurRadius: 8),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Colors.black87,
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: images.isEmpty
                ? _buildNoImagePlaceholder()
                : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    onPageChanged:
                    controller.updateCurrentImageIndex,
                    itemCount: images.length,
                    itemBuilder: (context, index) {
                      return SizedBox.expand(
                        child: CachedNetworkImage(
                          imageUrl: images[index],
                          fit: BoxFit.contain,
                          alignment: Alignment.center,
                          placeholder: (_, __) => Center(
                            child: CircularProgressIndicator(
                              color: _blue,
                              strokeWidth: 2.4,
                            ),
                          ),
                          errorWidget: (_, __, ___) => Center(
                            child: Icon(
                              Icons.image_not_supported_rounded,
                              size: 66,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (images.length > 1)
                  Container(
                    height: thumbnailStripHeight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: _lineLight),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: images.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        return Obx(() {
                          final selected =
                              controller.currentImageIndex.value ==
                                  index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () {
                              if (controller
                                  .pageController.hasClients) {
                                controller.pageController.animateToPage(
                                  index,
                                  duration: const Duration(
                                    milliseconds: 320,
                                  ),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                              controller.updateCurrentImageIndex(index);
                            },
                            child: AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 200),
                              width: 56,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: selected ? _blue : _line,
                                  width: selected ? 2 : 1,
                                ),
                                boxShadow: selected
                                    ? [
                                  BoxShadow(
                                    color:
                                    _blue.withOpacity(0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius:
                                BorderRadius.circular(9),
                                child: CachedNetworkImage(
                                  imageUrl: images[index],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) =>
                                      ColoredBox(
                                        color: _chipBg,
                                      ),
                                  errorWidget: (_, __, ___) =>
                                      ColoredBox(
                                        color: _chipBg,
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: _mutedLight,
                                          size: 20,
                                        ),
                                      ),
                                ),
                              ),
                            ),
                          );
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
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
              'No Image Available',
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

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lineLight),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 28, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
*/



/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';
import 'package:shopfinder/app/utils/app_constants.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: true,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shop Logo
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.grey.shade100,
                  child:
                      shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                          ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: shop.shopLogo!,
                              fit: BoxFit.cover,
                              width: 64,
                              height: 64,
                              placeholder:
                                  (_, __) => const Icon(
                                    Icons.store_rounded,
                                    size: 36,
                                    color: Colors.grey,
                                  ),
                              errorWidget:
                                  (_, __, ___) => const Icon(
                                    Icons.store_rounded,
                                    size: 36,
                                    color: Colors.grey,
                                  ),
                            ),
                          )
                          : const Icon(
                            Icons.store_rounded,
                            size: 36,
                            color: Colors.grey,
                          ),
                ),

                const SizedBox(width: 16),

                // Shop Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? "Shop Name",
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (shop.shopVerified ?? false)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified,
                                size: 18,
                                color: Colors.blue.shade600,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 4),

                      // Address
                      if (shop.address != null && shop.address!.isNotEmpty)
                        Text(
                          formatShopAddressCompact(shop.address),
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.grey.shade700,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                " Related Products in this shop",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
                  snapshot.data!
                      .where(
                        (p) =>
                            p.productId != excludeProductId &&
                            !(p.isDeleted ?? false),
                      )
                      .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Text(
            "Similar products nearby",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = product.generalAttributes ?? {};
    final categorySpecific = product.categorySpecificAttributes ?? {};
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300, width: 0.8),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            Divider(height: 1, thickness: 0.5, color: Colors.grey.shade300),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final sellingPrice =
        product.generalAttributes?['sellingPrice'] as num? ?? 0;
    final mrp = product.generalAttributes?['mrp'] as num? ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final brand = product.generalAttributes?["brand"] ?? 'Brand';

    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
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
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.3,
            ),
          ),

          const SizedBox(height: 10),
          // Brand + Verified Badge (fixed position)
          Row(
            children: [
              Text(
                (brand.toString().isNotEmpty) ? brand : AppBranding.name,
                style: TextStyle(
                  fontSize: (brand.toString().isNotEmpty) ? 16 : 12,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.verified,
                size: 16,
                color:
                    (brand.toString().isNotEmpty)
                        ? Colors.blue[600]
                        : Colors.grey,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  children: [
                    Text(
                      '₹$mrp',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (discountPercentage > 0)
                      Text(
                        '$discountPercentage% off',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
    CustomerProductDetailsController controller,
    BuildContext context,
  ) {
    final images = controller.allImages;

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
      flexibleSpace: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.transparent, width: 10),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(10),
            bottom: Radius.circular(10),
          ),
          child: FlexibleSpaceBar(
            background:
                images.isEmpty
                    ? _buildNoImagePlaceholder()
                    : Stack(
                      children: [
                        // Image Carousel
                        PageView.builder(
                          controller: controller.pageController,
                          onPageChanged: controller.updateCurrentImageIndex,
                          itemCount: images.length,
                          itemBuilder: (context, index) {
                            return CachedNetworkImage(
                              imageUrl: images[index],
                              fit: BoxFit.cover,
                              placeholder:
                                  (_, __) => Container(
                                    color: Colors.grey.shade200,
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                              errorWidget:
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

                        // Premium Badge
                        if (product.isPremium)
                          Positioned(
                            bottom: 25,
                            left: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFD700),
                                    Color(0xFFFFA500),
                                  ],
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
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    "Premium",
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
                        Positioned(
                          bottom: 30,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  product.generalAttributes?['inStock'] == true
                                      ? Colors.green.shade500
                                      : Colors.red.shade500,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (product.generalAttributes?['inStock'] ==
                                                  true
                                              ? Colors.green
                                              : Colors.red)
                                          .withOpacity(0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.1,
                              ),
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
                              child: Obx(
                                () => Text(
                                  "${controller.currentImageIndex.value + 1} / ${images.length}",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
          ),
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

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: CircleAvatar(radius: 28, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/


/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFD), _page],
        ),
      ),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp.toString()) ?? 0;
    final brand = (product.generalAttributes?['brand'] ?? AppBranding.name)
        .toString()
        .trim();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: _blue,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '₹$mrp',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
              if (discountPercentage > 0) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 420,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _navy,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: _navy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: _navy.withOpacity(0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: images.isEmpty
              ? _buildNoImagePlaceholder()
              : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.updateCurrentImageIndex,
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return ColoredBox(
                    color: Colors.white,
                    child: CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF3F5FA),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _blue,
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => ColoredBox(
                        color: const Color(0xFFF3F5FA),
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          size: 72,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x660B1736),
                        ],
                        stops: [0.0, 0.68, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              if (product.isPremium)
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_gold, Color(0xFFF0C56E)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withOpacity(0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'SPECIAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: inStock
                        ? const Color(0xFF168447)
                        : const Color(0xFFC43D4B),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    inStock ? 'IN STOCK' : 'OUT OF STOCK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  top: 70,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.16),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Obx(
                          () => Text(
                        '${controller.currentImageIndex.value + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: const Color(0xFFF3F5FA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
*/

/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFD), _page],
        ),
      ),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return 'Address not available';

    if (address is String) {
      final value = address.trim();
      return value.isEmpty ? 'Address not available' : value;
    }

    final parts = <String>[];

    void addPart(dynamic value) {
      if (value == null) return;
      final text = value.toString().trim();
      if (text.isNotEmpty && !parts.contains(text)) {
        parts.add(text);
      }
    }

    if (address is Map) {
      for (final key in const [
        'houseNumber',
        'building',
        'addressLine1',
        'addressLine2',
        'street',
        'area',
        'locality',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ]) {
        addPart(address[key]);
      }
    } else if (address is Iterable) {
      for (final value in address) {
        addPart(value);
      }
    } else {
      addPart(address);
    }

    return parts.isEmpty ? 'Address not available' : parts.join(', ');
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp.toString()) ?? 0;
    final brand = (product.generalAttributes?['brand'] ?? AppBranding.name)
        .toString()
        .trim();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: _blue,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '₹$mrp',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
              if (discountPercentage > 0) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 420,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _navy,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: _navy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: _navy.withOpacity(0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: images.isEmpty
              ? _buildNoImagePlaceholder()
              : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.updateCurrentImageIndex,
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return ColoredBox(
                    color: Colors.white,
                    child: CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF3F5FA),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _blue,
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => ColoredBox(
                        color: const Color(0xFFF3F5FA),
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          size: 72,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x660B1736),
                        ],
                        stops: [0.0, 0.68, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              if (product.isPremium)
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_gold, Color(0xFFF0C56E)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withOpacity(0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'SPECIAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: inStock
                        ? const Color(0xFF168447)
                        : const Color(0xFFC43D4B),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    inStock ? 'IN STOCK' : 'OUT OF STOCK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  top: 70,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.16),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Obx(
                          () => Text(
                        '${controller.currentImageIndex.value + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: const Color(0xFFF3F5FA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  ProductModel get product => widget.product;

  int _selectedDetailsTab = 0;
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildImageGalleryAppBar(_controller, context),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabbedProductInformation(product),
                const SizedBox(height: 4),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  FutureBuilder<ShopModel?>(
                    future: FirestoreService().getShop(product.shopId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShopHeaderShimmer();
                      }
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const SizedBox.shrink();
                      }
                      return _buildShopHeader(snapshot.data!);
                    },
                  ),
                const SizedBox(height: 10),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  _buildShopProductsSection(
                    product.shopId!,
                    product.productId,
                  ),
                const SizedBox(height: 24),
                if (product.categoryId != null &&
                    product.categoryId!.isNotEmpty &&
                    product.shopId != null &&
                    product.shopId!.isNotEmpty)
                  _buildNearbyProductsSection(product),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F8),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _buildDetailsTabButton(
                  index: 0,
                  label: 'Overview',
                  icon: Icons.subject_rounded,
                ),
                _buildDetailsTabButton(
                  index: 1,
                  label: 'Product details',
                  icon: Icons.tune_rounded,
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1,
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(_selectedDetailsTab),
              child: _selectedDetailsTab == 0
                  ? _buildOverviewTab(product)
                  : _buildSpecificationsTab(product),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedDetailsTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab != index) {
              setState(() => _selectedDetailsTab = index);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _navy.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _muted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _muted,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                brand,
                style: const TextStyle(
                  color: _blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /*Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      general.remove(key);
      categorySpecific.remove(key);
    }

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (general.isNotEmpty)
            AttributeSection(
              title: 'General Details',
              attributes: general,
            ),
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: 'Product Details & Material',
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }*/
  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    // Merge both maps into one
    final merged = <String, dynamic>{
      ...general,
      ...categorySpecific,
    };

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      merged.remove(key);
    }

    if (merged.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AttributeSection(
            title: 'General Details',
            attributes: merged,
          ),
        ],
      ),
    );
  }


  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 490,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _ink,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: kToolbarHeight),
              child: images.isEmpty
                  ? _buildNoImagePlaceholder()
                  : Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          controller: controller.pageController,
                          onPageChanged:
                          controller.updateCurrentImageIndex,
                          itemCount: images.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(
                                44,
                                18,
                                44,
                                12,
                              ),
                              child: CachedNetworkImage(
                                imageUrl: images[index],
                                fit: BoxFit.contain,
                                placeholder: (_, __) => const Center(
                                  child: CircularProgressIndicator(
                                    color: _blue,
                                    strokeWidth: 2.4,
                                  ),
                                ),
                                errorWidget: (_, __, ___) => Center(
                                  child: Icon(
                                    Icons.image_not_supported_rounded,
                                    size: 66,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        if (product.isPremium)
                          Positioned(
                            left: 16,
                            top: 12,
                            child: _buildGalleryBadge(
                              label: 'SPECIAL',
                              color: _gold,
                              icon: Icons.auto_awesome_rounded,
                            ),
                          ),
                        Positioned(
                          right: 16,
                          top: 12,
                          child: _buildGalleryBadge(
                            label: inStock ? 'IN STOCK' : 'OUT OF STOCK',
                            color: inStock
                                ? const Color(0xFF168447)
                                : const Color(0xFFC43D4B),
                          ),
                        ),
                        if (images.length > 1)
                          Positioned(
                            right: 16,
                            bottom: 10,
                            child: Obx(
                                  () => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _navy.withOpacity(0.88),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${controller.currentImageIndex.value + 1} / ${images.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (images.length > 1)
                    Container(
                      height: 86,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFF0F2F6)),
                        ),
                      ),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: images.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          return Obx(() {
                            final selected =
                                controller.currentImageIndex.value ==
                                    index;
                            return InkWell(
                              borderRadius: BorderRadius.circular(13),
                              onTap: () {
                                if (controller
                                    .pageController.hasClients) {
                                  controller.pageController.animateToPage(
                                    index,
                                    duration: const Duration(
                                      milliseconds: 320,
                                    ),
                                    curve: Curves.easeOutCubic,
                                  );
                                }
                                controller.updateCurrentImageIndex(index);
                              },
                              child: AnimatedContainer(
                                duration:
                                const Duration(milliseconds: 200),
                                width: 64,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: selected ? _blue : _line,
                                    width: selected ? 2 : 1,
                                  ),
                                  boxShadow: selected
                                      ? [
                                    BoxShadow(
                                      color:
                                      _blue.withOpacity(0.14),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                      : null,
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                  BorderRadius.circular(9),
                                  child: CachedNetworkImage(
                                    imageUrl: images[index],
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) =>
                                    const ColoredBox(
                                      color: Color(0xFFF3F5FA),
                                    ),
                                    errorWidget: (_, __, ___) =>
                                    const ColoredBox(
                                      color: Color(0xFFF3F5FA),
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        color: _muted,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryBadge({
    required String label,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.22),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 13),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

/*

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  ProductModel get product => widget.product;

  int _selectedDetailsTab = 0;
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildImageGalleryAppBar(_controller, context),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabbedProductInformation(product),
                const SizedBox(height: 4),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  FutureBuilder<ShopModel?>(
                    future: FirestoreService().getShop(product.shopId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShopHeaderShimmer();
                      }
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const SizedBox.shrink();
                      }
                      return _buildShopHeader(snapshot.data!);
                    },
                  ),
                const SizedBox(height: 10),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  _buildShopProductsSection(
                    product.shopId!,
                    product.productId,
                  ),
                const SizedBox(height: 24),
                if (product.categoryId != null &&
                    product.categoryId!.isNotEmpty &&
                    product.shopId != null &&
                    product.shopId!.isNotEmpty)
                  _buildNearbyProductsSection(product),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F8),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
            ),
            child: Row(
              children: [
                _buildDetailsTabButton(
                  index: 0,
                  label: 'Overview',
                  icon: Icons.subject_rounded,
                ),
                _buildDetailsTabButton(
                  index: 1,
                  label: 'Product details',
                  icon: Icons.tune_rounded,
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1,
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(_selectedDetailsTab),
              child: _selectedDetailsTab == 0
                  ? _buildOverviewTab(product)
                  : _buildSpecificationsTab(product),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedDetailsTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab != index) {
              setState(() => _selectedDetailsTab = index);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _navy.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _muted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _muted,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                brand,
                style: const TextStyle(
                  color: _blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    final details = _mergeAndOrderProductDetails(general, categorySpecific);

    if (details.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: details.entries.toList().asMap().entries.map((indexed) {
          final entry = indexed.value;
          final isLast = indexed.key == details.length - 1;
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : const Border(
                bottom: BorderSide(color: Color(0xFFF0F2F6)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 118,
                  child: Text(
                    _formatAttributeLabel(entry.key),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _formatAttributeValue(entry.value),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Map<String, dynamic> _mergeAndOrderProductDetails(
      Map<String, dynamic> general,
      Map<String, dynamic> categorySpecific,
      ) {
    final sourceEntries = <MapEntry<String, dynamic>>[
      ...general.entries,
      ...categorySpecific.entries,
    ];
    const hiddenKeys = {
      'sellingprice',
      'mrp',
      'description',
      'productdescription',
    };

    MapEntry<String, dynamic>? shelfLife;
    for (final entry in sourceEntries) {
      final normalized = _normalizeAttributeKey(entry.key);
      if (normalized == 'shelflife' && _hasAttributeValue(entry.value)) {
        shelfLife = entry;
      }
    }

    final ordered = <String, dynamic>{};
    var shelfLifeAdded = false;
    for (final entry in sourceEntries) {
      final normalized = _normalizeAttributeKey(entry.key);
      if (hiddenKeys.contains(normalized) ||
          normalized == 'shelflife' ||
          !_hasAttributeValue(entry.value)) {
        continue;
      }

      ordered[entry.key] = entry.value;
      if (!shelfLifeAdded &&
          shelfLife != null &&
          normalized.contains('weight')) {
        ordered[shelfLife.key] = shelfLife.value;
        shelfLifeAdded = true;
      }
    }

    if (!shelfLifeAdded && shelfLife != null) {
      ordered[shelfLife.key] = shelfLife.value;
    }
    return ordered;
  }

  String _normalizeAttributeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _hasAttributeValue(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is Iterable) return value.isNotEmpty;
    if (value is Map) return value.isNotEmpty;
    return true;
  }

  String _formatAttributeLabel(String key) {
    final spaced = key
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .trim();
    if (spaced.isEmpty) return key;
    return spaced
        .split(RegExp(r'\s+'))
        .map(
          (word) => word.isEmpty
          ? word
          : '${word[0].toUpperCase()}${word.substring(1)}',
    )
        .join(' ');
  }

  String _formatAttributeValue(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is Iterable) {
      return value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.values.map((item) => item.toString()).join(', ');
    }
    return value.toString();
  }

  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final mediaQuery = MediaQuery.of(context);
    final imageWidth = mediaQuery.size.width * (408 / 540);
    final imageHeight = imageWidth / (408 / 241);
    final thumbnailStripHeight = images.length > 1 ? 72.0 : 0.0;
    final galleryHeight =
        mediaQuery.padding.top + imageHeight + thumbnailStripHeight + 16;

    return SliverAppBar(
      expandedHeight: galleryHeight,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: images.isEmpty
                ? _buildNoImagePlaceholder()
                : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    onPageChanged:
                    controller.updateCurrentImageIndex,
                    itemCount: images.length,
                    itemBuilder: (context, index) {
                      return Center(
                        child: SizedBox(
                          width: imageWidth,
                          height: imageHeight,
                          child: CachedNetworkImage(
                            imageUrl: images[index],
                            fit: BoxFit.contain,
                            placeholder: (_, __) => const Center(
                              child: CircularProgressIndicator(
                                color: _blue,
                                strokeWidth: 2.4,
                              ),
                            ),
                            errorWidget: (_, __, ___) => Center(
                              child: Icon(
                                Icons.image_not_supported_rounded,
                                size: 66,
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (images.length > 1)
                  Container(
                    height: thumbnailStripHeight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFF0F2F6)),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: images.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        return Obx(() {
                          final selected =
                              controller.currentImageIndex.value ==
                                  index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () {
                              if (controller
                                  .pageController.hasClients) {
                                controller.pageController.animateToPage(
                                  index,
                                  duration: const Duration(
                                    milliseconds: 320,
                                  ),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                              controller.updateCurrentImageIndex(index);
                            },
                            child: AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 200),
                              width: 56,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: selected ? _blue : _line,
                                  width: selected ? 2 : 1,
                                ),
                                boxShadow: selected
                                    ? [
                                  BoxShadow(
                                    color:
                                    _blue.withOpacity(0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius:
                                BorderRadius.circular(9),
                                child: CachedNetworkImage(
                                  imageUrl: images[index],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) =>
                                  const ColoredBox(
                                    color: Color(0xFFF3F5FA),
                                  ),
                                  errorWidget: (_, __, ___) =>
                                  const ColoredBox(
                                    color: Color(0xFFF3F5FA),
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      color: _muted,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

// lib/app/modules/product_details/customer_product_details_screen.dart





/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  // Palette aligned with the shop-details screen (AppColors.appBackgroundGradient,
  // white cards, grey borders, black87 text, blue.shade600 accent, green for savings).
  static final Color _shadow = Colors.black;
  static const Color _ink = Colors.black87;
  static final Color _muted = Colors.grey.shade700;
  static final Color _mutedLight = Colors.grey.shade600;
  static final Color _blue = Colors.blue.shade600;
  static final Color _accent = Colors.blue.shade600;
  static final Color _line = Colors.grey.shade300;
  static final Color _lineLight = Colors.grey.shade200;
  static final Color _chipBg = Colors.grey.shade100;

  ProductModel get product => widget.product;

  final ValueNotifier<int> _selectedDetailsTab = ValueNotifier<int>(0);
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    _selectedDetailsTab.dispose();
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        bottomNavigationBar: _buildCustomerActionBar(context, _controller),
        body: SafeArea(
          top: true,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildImageGalleryAppBar(_controller, context),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTabbedProductInformation(product),
                    const SizedBox(height: 4),
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }
                          return _buildShopHeader(snapshot.data!);
                        },
                      ),
                    const SizedBox(height: 10),
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),
                    const SizedBox(height: 24),
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty &&
                        product.shopId != null &&
                        product.shopId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerActionBar(
      BuildContext context,
      CustomerProductDetailsController controller,
      ) {
    final inStock = controller.isInStock;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _lineLight)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _openProductRequestSheet(
                  context,
                  controller,
                  orderIntent: false,
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 19),
                label: const Text('Enquiry'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _blue,
                  side: BorderSide(color: _blue),
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Obx(
                    () => ElevatedButton.icon(
                  onPressed: !inStock || controller.isSubmittingRequest.value
                      ? null
                      : () => _openProductRequestSheet(
                    context,
                    controller,
                    orderIntent: true,
                  ),
                  icon: controller.isSubmittingRequest.value
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.shopping_bag_outlined, size: 19),
                  label: Text(inStock ? 'Order Now' : 'Out of Stock'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF08A85A),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade400,
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openProductRequestSheet(
      BuildContext context,
      CustomerProductDetailsController controller, {
        required bool orderIntent,
      }) async {
    int quantity = 1;
    String fulfilmentMethod = 'pickup';
    final messageController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      orderIntent ? 'Request this product' : 'Ask about this product',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      product.productName ?? 'Product',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: _muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Quantity',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: quantity > 1
                              ? () => setModalState(() => quantity--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '$quantity',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setModalState(() => quantity++),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Fulfilment',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Pickup'),
                          selected: fulfilmentMethod == 'pickup',
                          onSelected: (_) => setModalState(
                                () => fulfilmentMethod = 'pickup',
                          ),
                        ),
                        ChoiceChip(
                          label: const Text('Delivery'),
                          selected: fulfilmentMethod == 'delivery',
                          onSelected: (_) => setModalState(
                                () => fulfilmentMethod = 'delivery',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: messageController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: orderIntent
                            ? 'Add an optional note for the shop'
                            : 'What would you like to ask?',
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: _lineLight),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: _lineLight),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Obx(
                          () => SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: controller.isSubmittingRequest.value
                              ? null
                              : () async {
                            final id = orderIntent
                                ? await controller.requestOrder(
                              quantity: quantity,
                              fulfilmentMethod: fulfilmentMethod,
                              message: messageController.text,
                            )
                                : await controller.submitEnquiry(
                              quantity: quantity,
                              fulfilmentMethod: fulfilmentMethod,
                              message: messageController.text,
                            );
                            if (id != null && sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: orderIntent
                                ? const Color(0xFF08A85A)
                                : _blue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: controller.isSubmittingRequest.value
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : Text(
                            orderIntent
                                ? 'Send Order Request'
                                : 'Send Enquiry',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (orderIntent) ...[
                      const SizedBox(height: 9),
                      Text(
                        'The shopkeeper must accept this request before it appears as a confirmed order.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          height: 1.35,
                          color: _mutedLight,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    messageController.dispose();
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line, width: 1),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: _chipBg,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Icon(
                        Icons.storefront_rounded,
                        color: _mutedLight,
                        size: 30,
                      ),
                      errorWidget: (_, __, ___) => Icon(
                        Icons.storefront_rounded,
                        color: _mutedLight,
                        size: 30,
                      ),
                    )
                        : Icon(
                      Icons.storefront_rounded,
                      color: _mutedLight,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          if (isVerified)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _mutedLight,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 13.5,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: _mutedLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 0, 1, 5),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _selectedDetailsTab,
        builder: (context, selectedTab, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _chipBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(9),
                  ),
                ),
                child: Row(
                  children: [
                    _buildDetailsTabButton(
                      selectedTab: selectedTab,
                      index: 0,
                      label: 'Overview',
                      icon: Icons.subject_rounded,
                    ),
                    _buildDetailsTabButton(
                      selectedTab: selectedTab,
                      index: 1,
                      label: 'Product details',
                      icon: Icons.tune_rounded,
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      axisAlignment: -1,
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey<int>(selectedTab),
                  child: selectedTab == 0
                      ? _buildOverviewTab(product)
                      : _buildSpecificationsTab(product),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int selectedTab,
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = selectedTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab.value != index) {
              _selectedDetailsTab.value = index;
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _shadow.withOpacity(0.07),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _mutedLight),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _mutedLight,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Row(
              children: [
                Text(
                  brand,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.verified, size: 16, color: _blue),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 22,
                  height: 1,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: TextStyle(
                    color: _mutedLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Text(
                  '$discountPercentage% off',
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _mutedLight,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    // Merge both maps into one
    final merged = <String, dynamic>{
      ...general,
      ...categorySpecific,
    };

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      merged.remove(key);
    }

    if (merged.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _mutedLight, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AttributeSection(
            title: 'General Details',
            attributes: merged,
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _mergeAndOrderProductDetails(
      Map<String, dynamic> general,
      Map<String, dynamic> categorySpecific,
      ) {
    final sourceEntries = <MapEntry<String, dynamic>>[
      ...general.entries,
      ...categorySpecific.entries,
    ];
    const hiddenKeys = {'sellingprice', 'mrp', 'description'};

    MapEntry<String, dynamic>? shelfLife;
    for (final entry in sourceEntries) {
      final canonicalKey = _canonicalAttributeKey(entry.key);
      if (canonicalKey == 'shelflife' && _hasAttributeValue(entry.value)) {
        shelfLife = entry;
      }
    }

    final ordered = <String, dynamic>{};
    final seenKeys = <String>{};
    var shelfLifeAdded = false;
    for (final entry in sourceEntries) {
      final canonicalKey = _canonicalAttributeKey(entry.key);
      if (hiddenKeys.contains(canonicalKey) ||
          canonicalKey == 'shelflife' ||
          seenKeys.contains(canonicalKey) ||
          !_hasAttributeValue(entry.value)) {
        continue;
      }

      seenKeys.add(canonicalKey);
      ordered[entry.key] = entry.value;
      if (!shelfLifeAdded &&
          shelfLife != null &&
          canonicalKey.contains('weight')) {
        ordered[shelfLife.key] = shelfLife.value;
        seenKeys.add('shelflife');
        shelfLifeAdded = true;
      }
    }

    if (!shelfLifeAdded && shelfLife != null) {
      ordered[shelfLife.key] = shelfLife.value;
    }
    return ordered;
  }

  String _canonicalAttributeKey(String key) {
    var normalized = _normalizeAttributeKey(key);
    for (final prefix in const ['product', 'general']) {
      if (normalized.startsWith(prefix) && normalized.length > prefix.length) {
        normalized = normalized.substring(prefix.length);
        break;
      }
    }
    return normalized;
  }

  String _normalizeAttributeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _hasAttributeValue(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is Iterable) return value.isNotEmpty;
    if (value is Map) return value.isNotEmpty;
    return true;
  }

  String _formatAttributeLabel(String key) {
    final spaced = key
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .trim();
    if (spaced.isEmpty) return key;
    return spaced
        .split(RegExp(r'\s+'))
        .map(
          (word) => word.isEmpty
          ? word
          : '${word[0].toUpperCase()}${word.substring(1)}',
    )
        .join(' ');
  }

  String _formatAttributeValue(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is Iterable) {
      return value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.values.map((item) => item.toString()).join(', ');
    }
    return value.toString();
  }

  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    // The image now fills the entire width/height of this box via
    // BoxFit.contain, so its edges touch the box on whichever axis
    // matches its own orientation (landscape photo -> left/right edges
    // touch, portrait photo -> top/bottom edges touch), without altering
    // the image's own aspect ratio. Making this box taller extends the
    // gallery further down, right up to the tab card below it.
    final imageBoxHeight = 270;//screenWidth * 1.0;
    final thumbnailStripHeight = images.length > 1 ? 72.0 : 0.0;
    final galleryHeight =
        mediaQuery.padding.top + imageBoxHeight + thumbnailStripHeight;

    return SliverAppBar(
      expandedHeight: galleryHeight,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: _shadow.withOpacity(0.2), blurRadius: 8),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Colors.black87,
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: images.isEmpty
                ? _buildNoImagePlaceholder()
                : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    onPageChanged:
                    controller.updateCurrentImageIndex,
                    itemCount: images.length,
                    itemBuilder: (context, index) {
                      return SizedBox.expand(
                        child: CachedNetworkImage(
                          imageUrl: images[index],
                          fit: BoxFit.contain,
                          alignment: Alignment.center,
                          placeholder: (_, __) => Center(
                            child: CircularProgressIndicator(
                              color: _blue,
                              strokeWidth: 2.4,
                            ),
                          ),
                          errorWidget: (_, __, ___) => Center(
                            child: Icon(
                              Icons.image_not_supported_rounded,
                              size: 66,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (images.length > 1)
                  Container(
                    height: thumbnailStripHeight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: _lineLight),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: images.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        return Obx(() {
                          final selected =
                              controller.currentImageIndex.value ==
                                  index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () {
                              if (controller
                                  .pageController.hasClients) {
                                controller.pageController.animateToPage(
                                  index,
                                  duration: const Duration(
                                    milliseconds: 320,
                                  ),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                              controller.updateCurrentImageIndex(index);
                            },
                            child: AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 200),
                              width: 56,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: selected ? _blue : _line,
                                  width: selected ? 2 : 1,
                                ),
                                boxShadow: selected
                                    ? [
                                  BoxShadow(
                                    color:
                                    _blue.withOpacity(0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius:
                                BorderRadius.circular(9),
                                child: CachedNetworkImage(
                                  imageUrl: images[index],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) =>
                                      ColoredBox(
                                        color: _chipBg,
                                      ),
                                  errorWidget: (_, __, ___) =>
                                      ColoredBox(
                                        color: _chipBg,
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: _mutedLight,
                                          size: 20,
                                        ),
                                      ),
                                ),
                              ),
                            ),
                          );
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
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
              'No Image Available',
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

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lineLight),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 28, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
*/



/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';
import 'package:shopfinder/app/utils/app_constants.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: true,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shop Logo
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.grey.shade100,
                  child:
                      shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                          ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: shop.shopLogo!,
                              fit: BoxFit.cover,
                              width: 64,
                              height: 64,
                              placeholder:
                                  (_, __) => const Icon(
                                    Icons.store_rounded,
                                    size: 36,
                                    color: Colors.grey,
                                  ),
                              errorWidget:
                                  (_, __, ___) => const Icon(
                                    Icons.store_rounded,
                                    size: 36,
                                    color: Colors.grey,
                                  ),
                            ),
                          )
                          : const Icon(
                            Icons.store_rounded,
                            size: 36,
                            color: Colors.grey,
                          ),
                ),

                const SizedBox(width: 16),

                // Shop Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? "Shop Name",
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (shop.shopVerified ?? false)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified,
                                size: 18,
                                color: Colors.blue.shade600,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 4),

                      // Address
                      if (shop.address != null && shop.address!.isNotEmpty)
                        Text(
                          formatShopAddressCompact(shop.address),
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Colors.grey.shade700,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                " Related Products in this shop",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
                  snapshot.data!
                      .where(
                        (p) =>
                            p.productId != excludeProductId &&
                            !(p.isDeleted ?? false),
                      )
                      .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: const Text(
            "Similar products nearby",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = product.generalAttributes ?? {};
    final categorySpecific = product.categorySpecificAttributes ?? {};
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300, width: 0.8),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            Divider(height: 1, thickness: 0.5, color: Colors.grey.shade300),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final sellingPrice =
        product.generalAttributes?['sellingPrice'] as num? ?? 0;
    final mrp = product.generalAttributes?['mrp'] as num? ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final brand = product.generalAttributes?["brand"] ?? 'Brand';

    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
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
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.3,
            ),
          ),

          const SizedBox(height: 10),
          // Brand + Verified Badge (fixed position)
          Row(
            children: [
              Text(
                (brand.toString().isNotEmpty) ? brand : AppBranding.name,
                style: TextStyle(
                  fontSize: (brand.toString().isNotEmpty) ? 16 : 12,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.verified,
                size: 16,
                color:
                    (brand.toString().isNotEmpty)
                        ? Colors.blue[600]
                        : Colors.grey,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  children: [
                    Text(
                      '₹$mrp',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (discountPercentage > 0)
                      Text(
                        '$discountPercentage% off',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
    CustomerProductDetailsController controller,
    BuildContext context,
  ) {
    final images = controller.allImages;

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
      flexibleSpace: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.transparent, width: 10),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(10),
            bottom: Radius.circular(10),
          ),
          child: FlexibleSpaceBar(
            background:
                images.isEmpty
                    ? _buildNoImagePlaceholder()
                    : Stack(
                      children: [
                        // Image Carousel
                        PageView.builder(
                          controller: controller.pageController,
                          onPageChanged: controller.updateCurrentImageIndex,
                          itemCount: images.length,
                          itemBuilder: (context, index) {
                            return CachedNetworkImage(
                              imageUrl: images[index],
                              fit: BoxFit.cover,
                              placeholder:
                                  (_, __) => Container(
                                    color: Colors.grey.shade200,
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                              errorWidget:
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

                        // Premium Badge
                        if (product.isPremium)
                          Positioned(
                            bottom: 25,
                            left: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFD700),
                                    Color(0xFFFFA500),
                                  ],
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
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    "Premium",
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
                        Positioned(
                          bottom: 30,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  product.generalAttributes?['inStock'] == true
                                      ? Colors.green.shade500
                                      : Colors.red.shade500,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (product.generalAttributes?['inStock'] ==
                                                  true
                                              ? Colors.green
                                              : Colors.red)
                                          .withOpacity(0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.1,
                              ),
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
                              child: Obx(
                                () => Text(
                                  "${controller.currentImageIndex.value + 1} / ${images.length}",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
          ),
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

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: CircleAvatar(radius: 28, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/


/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFD), _page],
        ),
      ),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp.toString()) ?? 0;
    final brand = (product.generalAttributes?['brand'] ?? AppBranding.name)
        .toString()
        .trim();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: _blue,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '₹$mrp',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
              if (discountPercentage > 0) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 420,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _navy,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: _navy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: _navy.withOpacity(0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: images.isEmpty
              ? _buildNoImagePlaceholder()
              : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.updateCurrentImageIndex,
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return ColoredBox(
                    color: Colors.white,
                    child: CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF3F5FA),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _blue,
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => ColoredBox(
                        color: const Color(0xFFF3F5FA),
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          size: 72,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x660B1736),
                        ],
                        stops: [0.0, 0.68, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              if (product.isPremium)
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_gold, Color(0xFFF0C56E)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withOpacity(0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'SPECIAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: inStock
                        ? const Color(0xFF168447)
                        : const Color(0xFFC43D4B),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    inStock ? 'IN STOCK' : 'OUT OF STOCK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  top: 70,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.16),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Obx(
                          () => Text(
                        '${controller.currentImageIndex.value + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: const Color(0xFFF3F5FA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
*/

/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatelessWidget {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    // Initialize controller with product if needed
    final controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
    );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF9FAFD), _page],
        ),
      ),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              // Image Gallery App Bar
              _buildImageGalleryAppBar(controller, context),

              // Product Content
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Header Section
                    _buildProductHeader(product),

                    _buildGeneralAndProductDetails(product),
                    const SizedBox(height: 10),

                    // 1. Shop Info Card
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }

                          final shop = snapshot.data!;
                          return _buildShopHeader(shop);
                        },
                      ),

                    const SizedBox(height: 10),

                    // 2 + 3. Products from this shop (we'll show "More from this shop")
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildShopProductsSection(
                        product.shopId!,
                        product.productId,
                      ),

                    const SizedBox(height: 24),

                    // 4. Nearby similar products (category-based + location)
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return 'Address not available';

    if (address is String) {
      final value = address.trim();
      return value.isEmpty ? 'Address not available' : value;
    }

    final parts = <String>[];

    void addPart(dynamic value) {
      if (value == null) return;
      final text = value.toString().trim();
      if (text.isNotEmpty && !parts.contains(text)) {
        parts.add(text);
      }
    }

    if (address is Map) {
      for (final key in const [
        'houseNumber',
        'building',
        'addressLine1',
        'addressLine2',
        'street',
        'area',
        'locality',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ]) {
        addPart(address[key]);
      }
    } else if (address is Iterable) {
      for (final value in address) {
        addPart(value);
      }
    } else {
      addPart(address);
    }

    return parts.isEmpty ? 'Address not available' : parts.join(', ');
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future: FirestoreService().getCustomerProductsByShop(product.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ========================================================
  // General & Product Details Section – Flipkart-like style
  // ========================================================

  Widget _buildGeneralAndProductDetails(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    // Remove fields that are already shown in the header
    general.remove('sellingPrice');
    general.remove('mrp');
    general.remove('brand');
    // general.remove('description');

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General Details Section
          if (general.isNotEmpty)
            AttributeSection(title: "General Details", attributes: general),

          // Divider only if both sections exist
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),

          // Product Details Section
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: "Product Details",
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  // Product Header
  Widget _buildProductHeader(ProductModel product) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp.toString()) ?? 0;
    final brand = (product.generalAttributes?['brand'] ?? AppBranding.name)
        .toString()
        .trim();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: _blue,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      brand,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹$sellingPrice',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '₹$mrp',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
              if (discountPercentage > 0) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Image Gallery App Bar with Carousel ────────────────────────────────────
  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 420,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: _navy,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: _navy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Container(
          margin: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _line),
            boxShadow: [
              BoxShadow(
                color: _navy.withOpacity(0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: images.isEmpty
              ? _buildNoImagePlaceholder()
              : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.updateCurrentImageIndex,
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return ColoredBox(
                    color: Colors.white,
                    child: CachedNetworkImage(
                      imageUrl: images[index],
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF3F5FA),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: _blue,
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                      errorWidget: (_, __, ___) => ColoredBox(
                        color: const Color(0xFFF3F5FA),
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          size: 72,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x660B1736),
                        ],
                        stops: [0.0, 0.68, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              if (product.isPremium)
                Positioned(
                  left: 16,
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_gold, Color(0xFFF0C56E)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withOpacity(0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'SPECIAL',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 16,
                bottom: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: inStock
                        ? const Color(0xFF168447)
                        : const Color(0xFFC43D4B),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text(
                    inStock ? 'IN STOCK' : 'OUT OF STOCK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
              if (images.length > 1)
                Positioned(
                  top: 70,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _navy,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.16),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Obx(
                          () => Text(
                        '${controller.currentImageIndex.value + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: const Color(0xFFF3F5FA),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

/*
// lib/app/modules/product_details/customer_product_details_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  ProductModel get product => widget.product;

  int _selectedDetailsTab = 0;
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildImageGalleryAppBar(_controller, context),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabbedProductInformation(product),
                const SizedBox(height: 4),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  FutureBuilder<ShopModel?>(
                    future: FirestoreService().getShop(product.shopId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShopHeaderShimmer();
                      }
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const SizedBox.shrink();
                      }
                      return _buildShopHeader(snapshot.data!);
                    },
                  ),
                const SizedBox(height: 10),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  _buildShopProductsSection(
                    product.shopId!,
                    product.productId,
                  ),
                const SizedBox(height: 24),
                if (product.categoryId != null &&
                    product.categoryId!.isNotEmpty &&
                    product.shopId != null &&
                    product.shopId!.isNotEmpty)
                  _buildNearbyProductsSection(product),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F8),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _buildDetailsTabButton(
                  index: 0,
                  label: 'Overview',
                  icon: Icons.subject_rounded,
                ),
                _buildDetailsTabButton(
                  index: 1,
                  label: 'Product details',
                  icon: Icons.tune_rounded,
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1,
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(_selectedDetailsTab),
              child: _selectedDetailsTab == 0
                  ? _buildOverviewTab(product)
                  : _buildSpecificationsTab(product),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedDetailsTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab != index) {
              setState(() => _selectedDetailsTab = index);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _navy.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _muted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _muted,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                brand,
                style: const TextStyle(
                  color: _blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /*Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      general.remove(key);
      categorySpecific.remove(key);
    }

    if (general.isEmpty && categorySpecific.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (general.isNotEmpty)
            AttributeSection(
              title: 'General Details',
              attributes: general,
            ),
          if (general.isNotEmpty && categorySpecific.isNotEmpty)
            const Divider(height: 1, thickness: 1, color: _line),
          if (categorySpecific.isNotEmpty)
            AttributeSection(
              title: 'Product Details & Material',
              attributes: categorySpecific,
            ),
        ],
      ),
    );
  }*/
  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    // Merge both maps into one
    final merged = <String, dynamic>{
      ...general,
      ...categorySpecific,
    };

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
    ]) {
      merged.remove(key);
    }

    if (merged.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AttributeSection(
            title: 'General Details',
            attributes: merged,
          ),
        ],
      ),
    );
  }


  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final inStock = product.generalAttributes?['inStock'] == true;

    return SliverAppBar(
      expandedHeight: 490,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      titleSpacing: 4,
      title: Text(
        product.productName ?? 'Product details',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _ink,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: kToolbarHeight),
              child: images.isEmpty
                  ? _buildNoImagePlaceholder()
                  : Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          controller: controller.pageController,
                          onPageChanged:
                          controller.updateCurrentImageIndex,
                          itemCount: images.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(
                                44,
                                18,
                                44,
                                12,
                              ),
                              child: CachedNetworkImage(
                                imageUrl: images[index],
                                fit: BoxFit.contain,
                                placeholder: (_, __) => const Center(
                                  child: CircularProgressIndicator(
                                    color: _blue,
                                    strokeWidth: 2.4,
                                  ),
                                ),
                                errorWidget: (_, __, ___) => Center(
                                  child: Icon(
                                    Icons.image_not_supported_rounded,
                                    size: 66,
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        if (product.isPremium)
                          Positioned(
                            left: 16,
                            top: 12,
                            child: _buildGalleryBadge(
                              label: 'SPECIAL',
                              color: _gold,
                              icon: Icons.auto_awesome_rounded,
                            ),
                          ),
                        Positioned(
                          right: 16,
                          top: 12,
                          child: _buildGalleryBadge(
                            label: inStock ? 'IN STOCK' : 'OUT OF STOCK',
                            color: inStock
                                ? const Color(0xFF168447)
                                : const Color(0xFFC43D4B),
                          ),
                        ),
                        if (images.length > 1)
                          Positioned(
                            right: 16,
                            bottom: 10,
                            child: Obx(
                                  () => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: _navy.withOpacity(0.88),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${controller.currentImageIndex.value + 1} / ${images.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (images.length > 1)
                    Container(
                      height: 86,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFF0F2F6)),
                        ),
                      ),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding:
                        const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: images.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          return Obx(() {
                            final selected =
                                controller.currentImageIndex.value ==
                                    index;
                            return InkWell(
                              borderRadius: BorderRadius.circular(13),
                              onTap: () {
                                if (controller
                                    .pageController.hasClients) {
                                  controller.pageController.animateToPage(
                                    index,
                                    duration: const Duration(
                                      milliseconds: 320,
                                    ),
                                    curve: Curves.easeOutCubic,
                                  );
                                }
                                controller.updateCurrentImageIndex(index);
                              },
                              child: AnimatedContainer(
                                duration:
                                const Duration(milliseconds: 200),
                                width: 64,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: selected ? _blue : _line,
                                    width: selected ? 2 : 1,
                                  ),
                                  boxShadow: selected
                                      ? [
                                    BoxShadow(
                                      color:
                                      _blue.withOpacity(0.14),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                      : null,
                                ),
                                child: ClipRRect(
                                  borderRadius:
                                  BorderRadius.circular(9),
                                  child: CachedNetworkImage(
                                    imageUrl: images[index],
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) =>
                                    const ColoredBox(
                                      color: Color(0xFFF3F5FA),
                                    ),
                                    errorWidget: (_, __, ___) =>
                                    const ColoredBox(
                                      color: Color(0xFFF3F5FA),
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        color: _muted,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryBadge({
    required String label,
    required Color color,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.22),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 13),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

/*

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../customer_widgets/ProductCardCompact.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  static const Color _navy = Color(0xFF0B1736);
  static const Color _ink = Color(0xFF111C36);
  static const Color _muted = Color(0xFF667085);
  static const Color _blue = Color(0xFF3563E9);
  static const Color _gold = Color(0xFFC9973E);
  static const Color _page = Color(0xFFF4F6FB);
  static const Color _line = Color(0xFFE5E9F2);

  ProductModel get product => widget.product;

  int _selectedDetailsTab = 0;
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildImageGalleryAppBar(_controller, context),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTabbedProductInformation(product),
                const SizedBox(height: 4),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  FutureBuilder<ShopModel?>(
                    future: FirestoreService().getShop(product.shopId!),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShopHeaderShimmer();
                      }
                      if (!snapshot.hasData || snapshot.data == null) {
                        return const SizedBox.shrink();
                      }
                      return _buildShopHeader(snapshot.data!);
                    },
                  ),
                const SizedBox(height: 10),
                if (product.shopId != null && product.shopId!.isNotEmpty)
                  _buildShopProductsSection(
                    product.shopId!,
                    product.productId,
                  ),
                const SizedBox(height: 24),
                if (product.categoryId != null &&
                    product.categoryId!.isNotEmpty &&
                    product.shopId != null &&
                    product.shopId!.isNotEmpty)
                  _buildNearbyProductsSection(product),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF7F9FF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _blue.withOpacity(0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _blue.withOpacity(0.10),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                      errorWidget: (_, __, ___) => const ColoredBox(
                        color: Color(0xFFF0F3FA),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: _muted,
                          size: 30,
                        ),
                      ),
                    )
                        : const ColoredBox(
                      color: Color(0xFFF0F3FA),
                      child: Icon(
                        Icons.storefront_rounded,
                        color: _muted,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.25,
                              ),
                            ),
                          ),
                          if (isVerified)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _muted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopProductsSection(String shopId, String? excludeProductId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'More from this shop',
          subtitle: 'Handpicked products from the same seller',
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 260,
          child: FutureBuilder<List<ProductModel>>(
            future: FirestoreService().getCustomerProductsByShop(shopId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildHorizontalProductsShimmer();
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No other products"));
              }

              final products =
              snapshot.data!
                  .where(
                    (p) =>
                p.productId != excludeProductId &&
                    !(p.isDeleted ?? false),
              )
                  .toList();

              if (products.isEmpty) {
                return const Center(child: Text("No other products available"));
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  final prod = products[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: prod),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(
          title: 'Similar products nearby',
          subtitle: 'Comparable options available around you',
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ProductModel>>(
          future:
          FirestoreService().getCustomerProductsByShop(currentProduct.shopId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildHorizontalProductsShimmer();
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text("No nearby similar products found")),
              );
            }

            final products = snapshot.data!;

            return SizedBox(
              height: 230,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: products.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ProductCardCompact(product: products[index]),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_gold, Color(0xFFF0C56E)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F8),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
            ),
            child: Row(
              children: [
                _buildDetailsTabButton(
                  index: 0,
                  label: 'Overview',
                  icon: Icons.subject_rounded,
                ),
                _buildDetailsTabButton(
                  index: 1,
                  label: 'Product details',
                  icon: Icons.tune_rounded,
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axisAlignment: -1,
                  child: child,
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<int>(_selectedDetailsTab),
              child: _selectedDetailsTab == 0
                  ? _buildOverviewTab(product)
                  : _buildSpecificationsTab(product),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedDetailsTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab != index) {
              setState(() => _selectedDetailsTab = index);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _navy.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _muted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _muted,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F3FA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                brand,
                style: const TextStyle(
                  color: _blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                '₹${_formatPrice(sellingPrice)}',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              if (mrpValue > 0)
                Text(
                  '₹${_formatPrice(mrp)}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercentage > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8EE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '$discountPercentage% OFF',
                    style: const TextStyle(
                      color: Color(0xFF168447),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    final details = _mergeAndOrderProductDetails(general, categorySpecific);

    if (details.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _muted, size: 19),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: details.entries.toList().asMap().entries.map((indexed) {
          final entry = indexed.value;
          final isLast = indexed.key == details.length - 1;
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: isLast
                  ? null
                  : const Border(
                bottom: BorderSide(color: Color(0xFFF0F2F6)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 118,
                  child: Text(
                    _formatAttributeLabel(entry.key),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _formatAttributeValue(entry.value),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Map<String, dynamic> _mergeAndOrderProductDetails(
      Map<String, dynamic> general,
      Map<String, dynamic> categorySpecific,
      ) {
    final sourceEntries = <MapEntry<String, dynamic>>[
      ...general.entries,
      ...categorySpecific.entries,
    ];
    const hiddenKeys = {
      'sellingprice',
      'mrp',
      'description',
      'productdescription',
    };

    MapEntry<String, dynamic>? shelfLife;
    for (final entry in sourceEntries) {
      final normalized = _normalizeAttributeKey(entry.key);
      if (normalized == 'shelflife' && _hasAttributeValue(entry.value)) {
        shelfLife = entry;
      }
    }

    final ordered = <String, dynamic>{};
    var shelfLifeAdded = false;
    for (final entry in sourceEntries) {
      final normalized = _normalizeAttributeKey(entry.key);
      if (hiddenKeys.contains(normalized) ||
          normalized == 'shelflife' ||
          !_hasAttributeValue(entry.value)) {
        continue;
      }

      ordered[entry.key] = entry.value;
      if (!shelfLifeAdded &&
          shelfLife != null &&
          normalized.contains('weight')) {
        ordered[shelfLife.key] = shelfLife.value;
        shelfLifeAdded = true;
      }
    }

    if (!shelfLifeAdded && shelfLife != null) {
      ordered[shelfLife.key] = shelfLife.value;
    }
    return ordered;
  }

  String _normalizeAttributeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _hasAttributeValue(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is Iterable) return value.isNotEmpty;
    if (value is Map) return value.isNotEmpty;
    return true;
  }

  String _formatAttributeLabel(String key) {
    final spaced = key
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .trim();
    if (spaced.isEmpty) return key;
    return spaced
        .split(RegExp(r'\s+'))
        .map(
          (word) => word.isEmpty
          ? word
          : '${word[0].toUpperCase()}${word.substring(1)}',
    )
        .join(' ');
  }

  String _formatAttributeValue(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is Iterable) {
      return value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.values.map((item) => item.toString()).join(', ');
    }
    return value.toString();
  }

  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final mediaQuery = MediaQuery.of(context);
    final imageWidth = mediaQuery.size.width * (408 / 540);
    final imageHeight = imageWidth / (408 / 241);
    final thumbnailStripHeight = images.length > 1 ? 72.0 : 0.0;
    final galleryHeight =
        mediaQuery.padding.top + imageHeight + thumbnailStripHeight + 16;

    return SliverAppBar(
      expandedHeight: galleryHeight,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: _navy.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _ink,
          ),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: images.isEmpty
                ? _buildNoImagePlaceholder()
                : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    onPageChanged:
                    controller.updateCurrentImageIndex,
                    itemCount: images.length,
                    itemBuilder: (context, index) {
                      return Center(
                        child: SizedBox(
                          width: imageWidth,
                          height: imageHeight,
                          child: CachedNetworkImage(
                            imageUrl: images[index],
                            fit: BoxFit.contain,
                            placeholder: (_, __) => const Center(
                              child: CircularProgressIndicator(
                                color: _blue,
                                strokeWidth: 2.4,
                              ),
                            ),
                            errorWidget: (_, __, ___) => Center(
                              child: Icon(
                                Icons.image_not_supported_rounded,
                                size: 66,
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (images.length > 1)
                  Container(
                    height: thumbnailStripHeight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFF0F2F6)),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: images.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        return Obx(() {
                          final selected =
                              controller.currentImageIndex.value ==
                                  index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () {
                              if (controller
                                  .pageController.hasClients) {
                                controller.pageController.animateToPage(
                                  index,
                                  duration: const Duration(
                                    milliseconds: 320,
                                  ),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                              controller.updateCurrentImageIndex(index);
                            },
                            child: AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 200),
                              width: 56,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: selected ? _blue : _line,
                                  width: selected ? 2 : 1,
                                ),
                                boxShadow: selected
                                    ? [
                                  BoxShadow(
                                    color:
                                    _blue.withOpacity(0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius:
                                BorderRadius.circular(9),
                                child: CachedNetworkImage(
                                  imageUrl: images[index],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) =>
                                  const ColoredBox(
                                    color: Color(0xFFF3F5FA),
                                  ),
                                  errorWidget: (_, __, ___) =>
                                  const ColoredBox(
                                    color: Color(0xFFF3F5FA),
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      color: _muted,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoImagePlaceholder() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.image_not_supported_outlined,
                size: 42,
                color: _muted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No image available',
              style: TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 32, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}*/

// lib/app/modules/product_details/customer_product_details_screen.dart





import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/product_sharing_service.dart';
import '../../../widgets/product_video_preview_button.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/product_similarity_service.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import '../customer_widgets/_AttributeSection.dart';
import '../customer_widgets/wishlist_heart_button.dart';
import 'customer_product_details_controller.dart';

class CustomerProductDetailsScreen extends StatefulWidget {
  final ProductModel product;

  const CustomerProductDetailsScreen({super.key, required this.product});

  @override
  State<CustomerProductDetailsScreen> createState() =>
      _CustomerProductDetailsScreenState();
}

class _CustomerProductDetailsScreenState
    extends State<CustomerProductDetailsScreen> {
  // Palette aligned with the shop-details screen (AppColors.appBackgroundGradient,
  // white cards, grey borders, black87 text, blue.shade600 accent, green for savings).
  static final Color _shadow = Colors.black;
  static const Color _ink = Colors.black87;
  static final Color _muted = Colors.grey.shade700;
  static final Color _mutedLight = Colors.grey.shade600;
  static final Color _blue = Colors.blue.shade600;
  static final Color _accent = Colors.blue.shade600;
  static final Color _line = Colors.grey.shade300;
  static final Color _lineLight = Colors.grey.shade200;
  static final Color _chipBg = Colors.grey.shade100;

  ProductModel get product => widget.product;

  final ValueNotifier<int> _selectedDetailsTab = ValueNotifier<int>(0);
  late final String _controllerTag;
  late final CustomerProductDetailsController _controller;
  late final Future<Map<String, List<ProductModel>>>
      _collectionRecommendationsFuture;
  late final Future<List<ProductModel>> _nearbyRecommendationsFuture;
  int _similarVisibleCount = 10;
  int _moreVisibleCount = 10;
  int _nearbyVisibleCount = 10;

  @override
  void initState() {
    super.initState();
    _controllerTag = 'product-details-${identityHashCode(this)}';
    _controller = Get.put<CustomerProductDetailsController>(
      CustomerProductDetailsController(product: product),
      tag: _controllerTag,
    );
    _collectionRecommendationsFuture =
        _loadCollectionAwareRecommendations(product);
    _nearbyRecommendationsFuture = _loadNearbySimilarProducts(product);
  }

  @override
  void dispose() {
    _selectedDetailsTab.dispose();
    if (Get.isRegistered<CustomerProductDetailsController>(
      tag: _controllerTag,
    )) {
      Get.delete<CustomerProductDetailsController>(tag: _controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          top: true,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildImageGalleryAppBar(_controller, context),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTabbedProductInformation(product),
                    const SizedBox(height: 4),
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      FutureBuilder<ShopModel?>(
                        future: FirestoreService().getShop(product.shopId!),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildShopHeaderShimmer();
                          }
                          if (!snapshot.hasData || snapshot.data == null) {
                            return const SizedBox.shrink();
                          }
                          return _buildShopHeader(snapshot.data!);
                        },
                      ),
                    const SizedBox(height: 10),
                    if (product.shopId != null && product.shopId!.isNotEmpty)
                      _buildCollectionAwareShopSections(product),
                    const SizedBox(height: 24),
                    if (product.categoryId != null &&
                        product.categoryId!.isNotEmpty &&
                        product.shopId != null &&
                        product.shopId!.isNotEmpty)
                      _buildNearbyProductsSection(product),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openEnquiryAndOrderSheet(
      BuildContext context,
      CustomerProductDetailsController controller,
      ) async {
    int quantity = 1;
    String fulfilmentMethod = 'pickup';
    String selectedAction = 'enquiry';
    bool submitting = false;
    final messageController = TextEditingController();

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (context, setModalState) {
              final orderIntent = selectedAction == 'order';
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: SingleChildScrollView(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Enquiry and Order',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: _ink,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close',
                              onPressed: submitting
                                  ? null
                                  : () => Navigator.of(sheetContext).pop(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          product.productName ?? 'Product',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: _muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F5F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _sheetTabButton(
                                  label: 'Enquiry',
                                  icon: Icons.chat_bubble_outline_rounded,
                                  selected: selectedAction == 'enquiry',
                                  enabled: !submitting,
                                  onTap: () => setModalState(() {
                                    selectedAction = 'enquiry';
                                    messageController.clear();
                                  }),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _sheetTabButton(
                                  label: controller.isInStock ? 'Order' : 'Order • Out',
                                  icon: Icons.shopping_bag_outlined,
                                  selected: selectedAction == 'order',
                                  enabled: !submitting && controller.isInStock,
                                  onTap: () => setModalState(() {
                                    selectedAction = 'order';
                                    messageController.clear();
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Quantity',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _ink,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: !submitting && quantity > 1
                                  ? () => setModalState(() => quantity--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '$quantity',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            IconButton(
                              onPressed: submitting
                                  ? null
                                  : () => setModalState(() => quantity++),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Fulfilment',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Pickup'),
                              selected: fulfilmentMethod == 'pickup',
                              onSelected: submitting
                                  ? null
                                  : (_) => setModalState(
                                    () => fulfilmentMethod = 'pickup',
                              ),
                            ),
                            ChoiceChip(
                              label: const Text('Delivery'),
                              selected: fulfilmentMethod == 'delivery',
                              onSelected: submitting
                                  ? null
                                  : (_) => setModalState(
                                    () => fulfilmentMethod = 'delivery',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: messageController,
                          enabled: !submitting,
                          minLines: 2,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: orderIntent
                                ? 'Add an optional note for the shop'
                                : 'What would you like to ask?',
                            filled: true,
                            fillColor: Colors.grey.shade50,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: _lineLight),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: _lineLight),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: submitting
                                ? null
                                : () async {
                              setModalState(() => submitting = true);
                              final id = orderIntent
                                  ? await controller.requestOrder(
                                quantity: quantity,
                                fulfilmentMethod: fulfilmentMethod,
                                message: messageController.text,
                              )
                                  : await controller.submitEnquiry(
                                quantity: quantity,
                                fulfilmentMethod: fulfilmentMethod,
                                message: messageController.text,
                              );

                              if (!sheetContext.mounted) return;
                              if (id != null) {
                                Navigator.of(sheetContext).pop();
                              } else {
                                setModalState(() => submitting = false);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: orderIntent
                                  ? const Color(0xFF08A85A)
                                  : _blue,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey.shade400,
                              elevation: 0,
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: submitting
                                ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : Text(
                              orderIntent
                                  ? 'Send Order Request'
                                  : 'Send Enquiry',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (orderIntent) ...[
                          const SizedBox(height: 9),
                          Text(
                            'The shopkeeper must accept this request before it becomes a confirmed order.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.35,
                              color: _mutedLight,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      messageController.dispose();
    }
  }

  Widget _sheetTabButton({
    required String label,
    required IconData icon,
    required bool selected,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: selected ? Border.all(color: _lineLight) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: !enabled
                    ? Colors.grey.shade400
                    : selected
                    ? const Color(0xFF08A85A)
                    : _muted,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: !enabled
                        ? Colors.grey.shade400
                        : selected
                        ? _ink
                        : _muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _requestOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? Colors.white : Colors.grey.shade100,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: enabled ? _lineLight : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: enabled
                      ? const Color(0xFFEAF7F0)
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: enabled
                      ? const Color(0xFF08A85A)
                      : Colors.grey.shade500,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: enabled ? _ink : Colors.grey.shade500,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: enabled ? _muted : Colors.grey.shade500,
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: enabled ? _mutedLight : Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop) {
    final isVerified = shop.shopVerified ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line, width: 1),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Get.toNamed(
              AppRoutes.customersShopDetails,
              arguments: {'shopId': shop.shopId},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: _chipBg,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: shop.shopLogo?.isNotEmpty == true
                        ? CachedNetworkImage(
                      imageUrl: shop.shopLogo!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Icon(
                        Icons.storefront_rounded,
                        color: _mutedLight,
                        size: 30,
                      ),
                      errorWidget: (_, __, ___) => Icon(
                        Icons.storefront_rounded,
                        color: _mutedLight,
                        size: 30,
                      ),
                    )
                        : Icon(
                      Icons.storefront_rounded,
                      color: _mutedLight,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              shop.shopName ?? 'Shop Name',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          if (isVerified)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: _blue,
                              ),
                            ),
                        ],
                      ),
                      if (shop.address != null && shop.address!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: _mutedLight,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                formatShopAddressCompact(shop.address),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 13.5,
                                  height: 1.3,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (isVerified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Verified shop',
                                style: TextStyle(
                                  color: _blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          Text(
                            'View shop',
                            style: TextStyle(
                              color: _blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: _blue,
                            size: 16,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<Map<String, List<ProductModel>>> _loadCollectionAwareRecommendations(
    ProductModel currentProduct,
  ) async {
    final shopId = currentProduct.shopId?.trim() ?? '';
    if (shopId.isEmpty) {
      return <String, List<ProductModel>>{
        'similar': <ProductModel>[],
        'more': <ProductModel>[],
      };
    }

    final allProducts = await FirestoreService().getCustomerProductsByShop(shopId);
    final candidates = allProducts
        .where(
          (item) =>
              item.productId != currentProduct.productId &&
              !(item.isDeleted ?? false),
        )
        .toList();

    final hasCollection = _deepestCollectionId(currentProduct).isNotEmpty;
    final similar = hasCollection
        ? candidates
            .where((item) => _isInExactCollection(item, currentProduct))
            .toList()
        : <ProductModel>[];

    final more = candidates.where((item) {
      if (!_isInImmediateParentScope(item, currentProduct)) return false;
      // Keep the two carousels useful instead of showing the same products in
      // both. "More from this shop" therefore favors the siblings/direct
      // products from the immediate parent scope.
      return !_isInExactCollection(item, currentProduct);
    }).toList();

    _shuffleRecommendationList(similar, 41);
    _shuffleRecommendationList(more, 97);

    return <String, List<ProductModel>>{
      'similar': similar,
      'more': more,
    };
  }

  String _cleanCollectionId(String? value) => value?.trim() ?? '';

  String _deepestCollectionId(ProductModel item) {
    final third = _cleanCollectionId(item.thirdCollectionId);
    if (third.isNotEmpty) return third;
    final second = _cleanCollectionId(item.subCollectionId);
    if (second.isNotEmpty) return second;
    return _cleanCollectionId(item.collectionId);
  }

  bool _isInExactCollection(ProductModel candidate, ProductModel current) {
    final currentRoot = _cleanCollectionId(current.collectionId);
    final currentSecond = _cleanCollectionId(current.subCollectionId);
    final currentThird = _cleanCollectionId(current.thirdCollectionId);

    if (currentThird.isNotEmpty) {
      return _cleanCollectionId(candidate.collectionId) == currentRoot &&
          _cleanCollectionId(candidate.subCollectionId) == currentSecond &&
          _cleanCollectionId(candidate.thirdCollectionId) == currentThird;
    }

    if (currentSecond.isNotEmpty) {
      return _cleanCollectionId(candidate.collectionId) == currentRoot &&
          _cleanCollectionId(candidate.subCollectionId) == currentSecond &&
          _cleanCollectionId(candidate.thirdCollectionId).isEmpty;
    }

    if (currentRoot.isNotEmpty) {
      return _cleanCollectionId(candidate.collectionId) == currentRoot &&
          _cleanCollectionId(candidate.subCollectionId).isEmpty &&
          _cleanCollectionId(candidate.thirdCollectionId).isEmpty;
    }

    return false;
  }

  bool _isInImmediateParentScope(
    ProductModel candidate,
    ProductModel current,
  ) {
    final currentRoot = _cleanCollectionId(current.collectionId);
    final currentSecond = _cleanCollectionId(current.subCollectionId);
    final currentThird = _cleanCollectionId(current.thirdCollectionId);

    if (currentThird.isNotEmpty) {
      // Level 3 -> its level-2 parent, including direct parent products and
      // sibling level-3 collections.
      return _cleanCollectionId(candidate.collectionId) == currentRoot &&
          _cleanCollectionId(candidate.subCollectionId) == currentSecond;
    }

    if (currentSecond.isNotEmpty) {
      // Level 2 -> its level-1 parent, including direct root products and
      // sibling level-2 / level-3 branches.
      return _cleanCollectionId(candidate.collectionId) == currentRoot;
    }

    // Level 1 -> shop-wide All. Unclassified products also use shop-wide All.
    return true;
  }

  void _shuffleRecommendationList(List<ProductModel> items, int salt) {
    if (items.length < 2) return;
    final seed = Object.hash(product.productId, salt);
    items.shuffle(Random(seed));
  }

  Widget _buildCollectionAwareShopSections(ProductModel currentProduct) {
    return FutureBuilder<Map<String, List<ProductModel>>>(
      future: _collectionRecommendationsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_deepestCollectionId(currentProduct).isNotEmpty) ...[
                _premiumSectionTitle(
                  title: 'Similar in Shop',
                  subtitle: 'More products from the same collection',
                ),
                const SizedBox(height: 10),
                _buildHorizontalProductsShimmer(),
                const SizedBox(height: 18),
              ],
              _premiumSectionTitle(
                title: 'More from this Shop',
                subtitle: 'Random picks from the collection above',
              ),
              const SizedBox(height: 10),
              _buildHorizontalProductsShimmer(),
            ],
          );
        }

        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Text('Unable to load more products from this shop.'),
          );
        }

        final data = snapshot.data ?? const <String, List<ProductModel>>{};
        final similar = data['similar'] ?? const <ProductModel>[];
        final more = data['more'] ?? const <ProductModel>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_deepestCollectionId(currentProduct).isNotEmpty) ...[
              _buildRecommendationSection(
                title: 'Similar in Shop',
                subtitle: 'More products from the same collection',
                products: similar,
                visibleCount: _similarVisibleCount,
                emptyMessage: 'No other products in this collection yet.',
                onLoadMore: similar.length > _similarVisibleCount
                    ? () => setState(() {
                          _similarVisibleCount = min(
                            _similarVisibleCount + 10,
                            similar.length,
                          );
                        })
                    : null,
              ),
              const SizedBox(height: 18),
            ],
            _buildRecommendationSection(
              title: 'More from this Shop',
              subtitle: _moreSectionSubtitle(currentProduct),
              products: more,
              visibleCount: _moreVisibleCount,
              emptyMessage: 'No more products are available in this section.',
              onLoadMore: more.length > _moreVisibleCount
                  ? () => setState(() {
                        _moreVisibleCount = min(
                          _moreVisibleCount + 10,
                          more.length,
                        );
                      })
                  : null,
            ),
          ],
        );
      },
    );
  }

  String _moreSectionSubtitle(ProductModel currentProduct) {
    if (_cleanCollectionId(currentProduct.thirdCollectionId).isNotEmpty ||
        _cleanCollectionId(currentProduct.subCollectionId).isNotEmpty) {
      return 'Random picks from the collection above';
    }
    return 'Random picks from across this shop';
  }

  Widget _buildRecommendationSection({
    required String title,
    required String subtitle,
    required List<ProductModel> products,
    required int visibleCount,
    required String emptyMessage,
    required VoidCallback? onLoadMore,
  }) {
    final count = min(visibleCount, products.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _premiumSectionTitle(title: title, subtitle: subtitle),
        const SizedBox(height: 10),
        if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              emptyMessage,
              style: TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 260,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: count,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ProductCardCompact(product: products[index]),
                );
              },
            ),
          ),
          if (onLoadMore != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
              child: Align(
                alignment: Alignment.center,
                child: OutlinedButton.icon(
                  onPressed: onLoadMore,
                  icon: const Icon(Icons.expand_more_rounded, size: 18),
                  label: Text(
                    'Load more (${products.length - count} left)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _accent,
                    side: BorderSide(color: _accent.withOpacity(0.35)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Future<List<ProductModel>> _loadNearbySimilarProducts(
    ProductModel currentProduct,
  ) async {
    final categoryId = currentProduct.categoryId?.trim() ?? '';
    final currentShopId = currentProduct.shopId?.trim() ?? '';
    if (categoryId.isEmpty || currentShopId.isEmpty) {
      return const <ProductModel>[];
    }

    final firestore = FirestoreService();
    final candidates = (await firestore.getCustomerProductsByCategory(categoryId))
        .where(
          (candidate) =>
              candidate.productId != currentProduct.productId &&
              candidate.isDeleted != true &&
              (candidate.shopId?.trim() ?? '').isNotEmpty &&
              candidate.shopId?.trim() != currentShopId,
        )
        .toList();

    if (candidates.isEmpty) return const <ProductModel>[];

    final shopIds = candidates
        .map((candidate) => candidate.shopId?.trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
    final shops = await firestore.getShopsByIds(shopIds);
    final shopsById = <String, ShopModel>{
      for (final shop in shops)
        if (shop.shopId.isNotEmpty && shop.isDeleted != true) shop.shopId: shop,
    };

    if (!Get.isRegistered<GlobalLocationService>()) {
      return const <ProductModel>[];
    }
    final location = Get.find<GlobalLocationService>();
    if (location.latitude.value == 0 || location.longitude.value == 0) {
      return const <ProductModel>[];
    }

    return ProductSimilarityService.instance.rankSimilarNearby(
      reference: currentProduct,
      candidates: candidates,
      shopsById: shopsById,
      userLatitude: location.latitude.value,
      userLongitude: location.longitude.value,
      maxDistanceKm: location.radius.value,
    );
  }

  Widget _buildNearbyProductsSection(ProductModel currentProduct) {
    return FutureBuilder<List<ProductModel>>(
      future: _nearbyRecommendationsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _premiumSectionTitle(
                title: 'Similar Products Nearby',
                subtitle: 'Related products from other nearby shops',
              ),
              const SizedBox(height: 10),
              _buildHorizontalProductsShimmer(),
            ],
          );
        }

        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Text('Unable to load similar nearby products right now.'),
          );
        }

        final products = snapshot.data ?? const <ProductModel>[];
        return _buildRecommendationSection(
          title: 'Similar Products Nearby',
          subtitle: 'Related products from other nearby shops',
          products: products,
          visibleCount: _nearbyVisibleCount,
          emptyMessage: 'No sufficiently similar products were found nearby.',
          onLoadMore: products.length > _nearbyVisibleCount
              ? () => setState(() {
                    _nearbyVisibleCount = min(
                      _nearbyVisibleCount + 10,
                      products.length,
                    );
                  })
              : null,
        );
      },
    );
  }

  Widget _premiumSectionTitle({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: _mutedLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Product summary and specifications tabs.

  Widget _buildTabbedProductInformation(ProductModel product) {
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 0, 1, 5),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: _selectedDetailsTab,
        builder: (context, selectedTab, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _chipBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(9),
                  ),
                ),
                child: Row(
                  children: [
                    _buildDetailsTabButton(
                      selectedTab: selectedTab,
                      index: 0,
                      label: 'Overview',
                      icon: Icons.subject_rounded,
                    ),
                    _buildDetailsTabButton(
                      selectedTab: selectedTab,
                      index: 1,
                      label: 'Product details',
                      icon: Icons.tune_rounded,
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      axisAlignment: -1,
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey<int>(selectedTab),
                  child: selectedTab == 0
                      ? _buildOverviewTab(product)
                      : _buildSpecificationsTab(product),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailsTabButton({
    required int selectedTab,
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = selectedTab == index;

    return Expanded(
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_selectedDetailsTab.value != index) {
              _selectedDetailsTab.value = index;
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? [
                BoxShadow(
                  color: _shadow.withOpacity(0.07),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: selected ? _blue : _mutedLight),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _ink : _mutedLight,
                      fontSize: 12,
                      fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );
    final sellingPrice = general['sellingPrice'];
    final mrp = general['mrp'];
    final mrpValue = mrp is num ? mrp : num.tryParse(mrp?.toString() ?? '') ?? 0;
    final brand = _nonEmptyText(general['brand']);
    final description = _firstNonEmptyText([
      general['description'],
      general['productDescription'],
      categorySpecific['description'],
      categorySpecific['productDescription'],
    ]);
    final discountPercentage = _calculateDiscountPercentage();

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (brand.isNotEmpty) ...[
            Row(
              children: [
                Text(
                  brand,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.verified, size: 16, color: _blue),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Text(
            product.productName ?? 'Product Name',
            style: const TextStyle(
              color: _ink,
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
    Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 10,
    runSpacing: 8,
    children: [
    Text(
    '₹${_formatPrice(sellingPrice)}',
    style: const TextStyle(
    color: _ink,
    fontSize: 22,
    height: 1,
    fontWeight: FontWeight.bold,
    ),
    ),
    if (mrpValue > 0 &&
    _formatPrice(mrp) != _formatPrice(sellingPrice))
    Text(
    '₹${_formatPrice(mrp)}',
    style: TextStyle(
    color: _mutedLight,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    decoration: TextDecoration.lineThrough,
    ),
    ),
    if (discountPercentage > 0 &&
    _formatPrice(mrp) != _formatPrice(sellingPrice))
    Text(
    '$discountPercentage% off',
    style: const TextStyle(
    color: Colors.green,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    ),
    ),
    ],
    ),
          const SizedBox(height: 7),
          Text(
            'Inclusive of applicable taxes',
            style: TextStyle(
              color: _mutedLight,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Divider(height: 1, color: _line),
          ),
          const Text(
            'Description',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description.isEmpty
                ? 'Product description is not available.'
                : description,
            style: TextStyle(
              color: _muted,
              fontSize: 13,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openEnquiryAndOrderSheet(context, _controller),
              /* onPressed: () {
    Get.snackbar(
    'Coming Soon',
    'Enquiry and Order will be available soon',
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: Colors.white,
    colorText: Colors.black87,
    margin: const EdgeInsets.all(12),
    borderRadius: 12,
    duration: const Duration(seconds: 2),
    );}, */

              icon: const Icon(Icons.forum_outlined, size: 19),
              label: const Text('Enquiry and Order'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF08A85A),
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecificationsTab(ProductModel product) {
    final general = Map<String, dynamic>.from(
      product.generalAttributes ?? const <String, dynamic>{},
    );
    final categorySpecific = Map<String, dynamic>.from(
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    );

    // Merge both maps into one
    final merged = <String, dynamic>{
      ...general,
      ...categorySpecific,
    };

    for (final key in const [
      'sellingPrice',
      'mrp',
      'description',
      'productDescription',
      'wishlistCount',
      'WishlistCount',
      'analyticsUpdatedAt',
      'AnalyticsUpdatedAt',
    ]) {
      merged.remove(key);
    }

    if (merged.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: _mutedLight, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'No additional product details are available.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AttributeSection(
            title: 'General Details',
            attributes: merged,
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _mergeAndOrderProductDetails(
      Map<String, dynamic> general,
      Map<String, dynamic> categorySpecific,
      ) {
    final sourceEntries = <MapEntry<String, dynamic>>[
      ...general.entries,
      ...categorySpecific.entries,
    ];
    const hiddenKeys = {'sellingprice', 'mrp', 'description'};

    MapEntry<String, dynamic>? shelfLife;
    for (final entry in sourceEntries) {
      final canonicalKey = _canonicalAttributeKey(entry.key);
      if (canonicalKey == 'shelflife' && _hasAttributeValue(entry.value)) {
        shelfLife = entry;
      }
    }

    final ordered = <String, dynamic>{};
    final seenKeys = <String>{};
    var shelfLifeAdded = false;
    for (final entry in sourceEntries) {
      final canonicalKey = _canonicalAttributeKey(entry.key);
      if (hiddenKeys.contains(canonicalKey) ||
          canonicalKey == 'shelflife' ||
          seenKeys.contains(canonicalKey) ||
          !_hasAttributeValue(entry.value)) {
        continue;
      }

      seenKeys.add(canonicalKey);
      ordered[entry.key] = entry.value;
      if (!shelfLifeAdded &&
          shelfLife != null &&
          canonicalKey.contains('weight')) {
        ordered[shelfLife.key] = shelfLife.value;
        seenKeys.add('shelflife');
        shelfLifeAdded = true;
      }
    }

    if (!shelfLifeAdded && shelfLife != null) {
      ordered[shelfLife.key] = shelfLife.value;
    }
    return ordered;
  }

  String _canonicalAttributeKey(String key) {
    var normalized = _normalizeAttributeKey(key);
    for (final prefix in const ['product', 'general']) {
      if (normalized.startsWith(prefix) && normalized.length > prefix.length) {
        normalized = normalized.substring(prefix.length);
        break;
      }
    }
    return normalized;
  }

  String _normalizeAttributeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _hasAttributeValue(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is Iterable) return value.isNotEmpty;
    if (value is Map) return value.isNotEmpty;
    return true;
  }

  String _formatAttributeLabel(String key) {
    final spaced = key
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .trim();
    if (spaced.isEmpty) return key;
    return spaced
        .split(RegExp(r'\s+'))
        .map(
          (word) => word.isEmpty
          ? word
          : '${word[0].toUpperCase()}${word.substring(1)}',
    )
        .join(' ');
  }

  String _formatAttributeValue(dynamic value) {
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is Iterable) {
      return value.map((item) => item.toString()).join(', ');
    }
    if (value is Map) {
      return value.values.map((item) => item.toString()).join(', ');
    }
    return value.toString();
  }

  String _nonEmptyText(dynamic value) {
    if (value == null) return '';
    final text = value.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  String _firstNonEmptyText(Iterable<dynamic> values) {
    for (final value in values) {
      final text = _nonEmptyText(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  String formatShopAddressCompact(dynamic address) {
    if (address == null) return '';
    if (address is String) return address.trim();

    if (address is Map) {
      const preferredKeys = [
        'addressLine',
        'addressLine1',
        'street',
        'area',
        'landmark',
        'city',
        'district',
        'state',
        'pincode',
        'postalCode',
      ];
      final parts = <String>[];
      for (final key in preferredKeys) {
        final value = _nonEmptyText(address[key]);
        if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
      }
      if (parts.isNotEmpty) return parts.join(', ');
    }

    if (address is Iterable) {
      return address
          .map(_nonEmptyText)
          .where((part) => part.isNotEmpty)
          .join(', ');
    }

    return _nonEmptyText(address);
  }

  String _formatPrice(dynamic value) {
    final number = value is num
        ? value
        : num.tryParse(value?.toString().replaceAll(',', '') ?? '');
    if (number == null) return '0';
    if (number == number.roundToDouble()) return number.toStringAsFixed(0);
    return number.toStringAsFixed(2);
  }

  int _calculateDiscountPercentage() {
    final rawSellingPrice = product.generalAttributes?['sellingPrice'];
    final rawMrp = product.generalAttributes?['mrp'];
    final sellingPrice = rawSellingPrice is num
        ? rawSellingPrice
        : num.tryParse(rawSellingPrice?.toString() ?? '') ?? 0;
    final mrp = rawMrp is num
        ? rawMrp
        : num.tryParse(rawMrp?.toString() ?? '') ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  Widget _buildImageGalleryAppBar(
      CustomerProductDetailsController controller,
      BuildContext context,
      ) {
    final images = controller.allImages;
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    // The image now fills the entire width/height of this box via
    // BoxFit.contain, so its edges touch the box on whichever axis
    // matches its own orientation (landscape photo -> left/right edges
    // touch, portrait photo -> top/bottom edges touch), without altering
    // the image's own aspect ratio. Making this box taller extends the
    // gallery further down, right up to the tab card below it.
    final imageBoxHeight = 270;//screenWidth * 1.0;
    final thumbnailStripHeight = images.length > 1 ? 72.0 : 0.0;
    final galleryHeight =
        mediaQuery.padding.top + imageBoxHeight + thumbnailStripHeight;

    return SliverAppBar(
      expandedHeight: galleryHeight,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: _ink,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: _shadow.withOpacity(0.2), blurRadius: 8),
          ],
        ),
        child: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Colors.black87,
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Center(
            child: IconButton(
              tooltip: 'Share product',
              icon: const Icon(Icons.share_outlined, color: Colors.black87),
              onPressed: () => ProductSharingService.shareProduct(context, product),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Center(
            child: WishlistHeartButton(product: product, size: 29),
          ),
        ),
        if (product.hasVideo)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Center(
              child: ProductVideoPreviewButton(product: product),
            ),
          ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: ColoredBox(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: images.isEmpty
                ? _buildNoImagePlaceholder()
                : Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller.pageController,
                    onPageChanged:
                    controller.updateCurrentImageIndex,
                    itemCount: images.length,
                    itemBuilder: (context, index) {
                      return SizedBox.expand(
                        child: CachedNetworkImage(
                          imageUrl: images[index],
                          fit: BoxFit.contain,
                          alignment: Alignment.center,
                          placeholder: (_, __) => Center(
                            child: CircularProgressIndicator(
                              color: _blue,
                              strokeWidth: 2.4,
                            ),
                          ),
                          errorWidget: (_, __, ___) => Center(
                            child: Icon(
                              Icons.image_not_supported_rounded,
                              size: 66,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (images.length > 1)
                  Container(
                    height: thumbnailStripHeight,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: _lineLight),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                      const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: images.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        return Obx(() {
                          final selected =
                              controller.currentImageIndex.value ==
                                  index;
                          return InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () {
                              if (controller
                                  .pageController.hasClients) {
                                controller.pageController.animateToPage(
                                  index,
                                  duration: const Duration(
                                    milliseconds: 320,
                                  ),
                                  curve: Curves.easeOutCubic,
                                );
                              }
                              controller.updateCurrentImageIndex(index);
                            },
                            child: AnimatedContainer(
                              duration:
                              const Duration(milliseconds: 200),
                              width: 56,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: selected ? _blue : _line,
                                  width: selected ? 2 : 1,
                                ),
                                boxShadow: selected
                                    ? [
                                  BoxShadow(
                                    color:
                                    _blue.withOpacity(0.14),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius:
                                BorderRadius.circular(9),
                                child: CachedNetworkImage(
                                  imageUrl: images[index],
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) =>
                                      ColoredBox(
                                        color: _chipBg,
                                      ),
                                  errorWidget: (_, __, ___) =>
                                      ColoredBox(
                                        color: _chipBg,
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: _mutedLight,
                                          size: 20,
                                        ),
                                      ),
                                ),
                              ),
                            ),
                          );
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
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
              'No Image Available',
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

  // Shop header shimmer (matches your ListTile style)
  Widget _buildShopHeaderShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lineLight),
        boxShadow: [
          BoxShadow(
            color: _shadow.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: const CircleAvatar(radius: 28, backgroundColor: Colors.white),
        ),
        title: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Container(width: 160, height: 16, color: Colors.white),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                width: 220,
                height: 12,
                margin: const EdgeInsets.only(top: 6),
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  // Horizontal product card list shimmer (for "Related Products" & "Similar products nearby")
  Widget _buildHorizontalProductsShimmer() {
    return SizedBox(
      height: 260,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 6, // show 5–6 fake placeholders
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Shimmer.fromColors(
              baseColor: Colors.grey.shade200,
              highlightColor: Colors.grey.shade50,
              child: Container(
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 160,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 140,
                            height: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: 100,
                            height: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Container(width: 80, height: 12, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
