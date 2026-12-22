// lib/modules/shopkeeper/dashboard/shop_dashboard_screen.dart
/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../../widgets/ShopDetailsBottomSheet.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: Colors.white, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  final controller = Get.find<ShopDashboardController>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Obx(() {
          if (controller.isLoading.value) return _buildShimmerUI(size);

          final shopData = controller.shop.value;
          if (shopData == null) {
            return const Center(child: Text("Shop not found"));
          }

          return RefreshIndicator(
            onRefresh: controller.refreshData,
            child: CustomScrollView(
              slivers: [
                // Main AppBar
                _buildSliverAppBar(context, size, shopData),

                // Selection Mode Toolbar - Pinned below AppBar when active
                Obx(
                  () =>
                      controller.isSelectionMode.value
                          ? _buildNewStickySectionHeader(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              color: AppColors.primary.withOpacity(0.1),
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: controller.clearSelection,
                                  ),
                                  Text(
                                    "${controller.selectedProductIds.length} selected",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(Icons.copy),
                                    onPressed: controller.copySelected,
                                    tooltip: "Copy",
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.star),
                                    onPressed:
                                        controller.toggleSpecialForSelected,
                                    tooltip: "Toggle Special",
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: controller.deleteSelected,
                                    tooltip: "Delete",
                                  ),
                                ],
                              ),
                            ),
                          )
                          : const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
                // === BANNERS SECTION ===
                SliverStickyHeader(
                  header: _buildStickySectionHeader(
                    title: "Banners",
                    child: TextButton.icon(
                      onPressed: () {
                        AddBannerBottomSheet.show(
                          context: context,
                          onSave: (imageUrl) async {
                            controller.refreshData();
                          },
                        );
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text(
                        "Add Banner",
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBannerSection(size),
                        SizedBox(height: size.height * 0.02),
                      ],
                    ),
                  ),
                ),

                /// Dynamic Category Sections
                ..._buildCategorySlivers(size),

                // === SPECIAL PRODUCTS SECTION ===
                SliverStickyHeader(
                  header: _buildStickySectionHeader(
                    title: "Special Products",
                    child: TextButton.icon(
                      onPressed: controller.openAddProduct,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text(
                        "Add Product",
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSpecialProductsSection(size),
                        SizedBox(height: size.height * 0.02),
                      ],
                    ),
                  ),
                ),

                // === ALL PRODUCTS SECTION ===
                SliverStickyHeader(
                  header: _buildStickySectionHeader(
                    title: controller.allProductLimit > 0
                        ? "All Products (${controller.totalProducts.value}/${controller.allProductLimit})"
                        : "All Products",
                    child: TextButton.icon(
                      onPressed: controller.openAddProduct,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text(
                        "Add Product",
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _buildAllProductsSection(size),
                  ),
                ),

                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          );
        }),
      ),
    );
  }

  // Your sticky header builder (must return a normal widget, not a sliver)
  Widget _buildStickySectionHeader({
    required String title,
    required Widget child,
  }) {
    return Column(
      children: [
        Divider(height: 10, color: AppColors.lightPrimary, thickness: 10.5),
        Container(
          height: 50,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              child,
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Size size, ShopModel shop) {
    return Obx(() {
      return SliverAppBar(
        expandedHeight: controller.isSearchOpen.value ? 60 : 360,
        floating: false,
        pinned: true,
        snap: false,
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
        elevation: 0,
        // Optional: subtle shadow when collapsed
        shadowColor: Colors.black.withOpacity(0.1),
        leading:
            controller.isSearchOpen.value
                ? null
                : LayoutBuilder(
                  builder: (context, constraints) {
                    final settings =
                        context
                            .dependOnInheritedWidgetOfExactType<
                              FlexibleSpaceBarSettings
                            >();
                    // If somehow settings are not available, default to showing leading (safe)
                    final bool isCollapsed =
                        settings == null
                            ? true
                            : settings.currentExtent <= settings.minExtent + 10;

                    return AnimatedOpacity(
                      opacity: 1.0,
                      duration: const Duration(milliseconds: 200),
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child:
                            (isCollapsed)
                                ? buildCircularAvatarWithCyanBorder(
                                  imageUrl: shop.shopLogo ?? '',
                                  radius: 20,
                                )
                                : Image.asset("assets/img/logo.png"),
                      ),
                    );
                  },
                ),
        titleSpacing: 0,

        title:
            controller.isSearchOpen.value
                ? Padding(
                  padding: const EdgeInsets.only(left: 10.0),
                  child: TextField(
                    controller: controller.searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: "Search products...",
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                    ),
                    style: const TextStyle(color: Colors.black87),
                  ),
                )
                : LayoutBuilder(
                  builder: (context, constraints) {
                    final settings =
                        context
                            .dependOnInheritedWidgetOfExactType<
                              FlexibleSpaceBarSettings
                            >();
                    final bool isCollapsed =
                        settings == null
                            ? true
                            : settings.currentExtent <= settings.minExtent + 10;

                    return AnimatedOpacity(
                      opacity: isCollapsed ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 300),
                      child: SafeArea(
                        child: Container(
                          color: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 5,
                          ), // match leading/actions spacing
                          child: ListTile(
                            minTileHeight: 0,
                            leading: null,
                            horizontalTitleGap: 0,
                            minLeadingWidth: 0,
                            title: Text(
                              shop.shopName ?? "My Shop",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                                letterSpacing: 0,
                              ),
                            ),
                            subtitle: Text(
                              shop.subCategory!,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    );
                  },
                ),

        actions:
            controller.isSearchOpen.value
                ? [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.black87),
                    onPressed: () {
                      controller.isSearchOpen.value = false;
                      controller.searchController.clear();
                    },
                  ),
                ]
                : [
                  TextButton.icon(
                    icon: const Icon(
                      Icons.shopping_cart_checkout_outlined,
                      size: 20,
                    ),
                    label: Text(
                      "Customer\nMode",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor: AppColors.primary.withOpacity(0.08),
                      // ← Light blue background (adjust opacity 0.06–0.12)
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      // Better touch area
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          5,
                        ), // Softer rounded corners
                      ),
                      minimumSize: const Size(
                        80,
                        40,
                      ), // Minimum size for better tap target
                    ),
                    onPressed:
                        () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
                  ),
                  IconButton(
                    tooltip: "Product Enquiries",
                    icon: const Icon(Icons.chat_bubble_outline, color: Colors.black87),
                    onPressed: () {
                      Get.toNamed(AppRoutes.productEnquiriesScreen);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.search, color: Colors.black87),
                    onPressed: () {
                      controller.isSearchOpen.value = true;
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_vert, color: Colors.black87),
                    onPressed: () {
                      _showMenuPopup(context);
                    },
                  ),
                ],

        flexibleSpace:
            controller.isSearchOpen.value
                ? null
                : FlexibleSpaceBar(
                  background: SafeArea(
                    child: _buildShopHeader(shop, size, context),
                  ),
                ),
      );
    });
  }

  Widget buildCircularAvatarWithCyanBorder({
    required String imageUrl,
    double radius = 30, // Adjust size as needed
    double borderWidth = 0.5,
  }) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: borderWidth),
      ),
      child: CircleAvatar(
        radius: radius - borderWidth,
        backgroundImage: NetworkImage(imageUrl),
        backgroundColor: Colors.grey.shade200,

        child:
            imageUrl.isEmpty
                ? Icon(Icons.person, size: radius, color: Colors.grey.shade600)
                : null,
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop, Size size, BuildContext context) {
    return GestureDetector(
      onTap: () {
        ShopDetailsBottomSheet.show(context, shop);
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          size.width * 0.00,
          60,
          size.width * 0.00,
          size.width * 0.0,
        ),
        child: Card(
          elevation: 5,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
            child: Column(
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: AppColors.lightPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(0),
                      topRight: Radius.circular(0),
                    ),
                  ),
                  child: ListTile(
                    leading: buildCircularAvatarWithCyanBorder(
                      imageUrl: shop.shopLogo ?? '',
                      radius: 30,
                    ),
                    title: Text(
                      shop.shopName ?? "My Shop",
                      maxLines: 1,
                      style: const TextStyle(
                        overflow: TextOverflow.ellipsis,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                        letterSpacing: -0.5,
                      ),
                    ),
                    subtitle: Text(
                      shop.subCategory!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    contentPadding: EdgeInsets.only(left: 10),
                    trailing: Transform.scale(
                      scale: 0.85,
                      child: Switch(
                        trackOutlineColor: WidgetStatePropertyAll(Colors.white),
                        value: controller.isShopOpen.value,
                        activeColor: AppColors.white,
                        activeTrackColor: AppColors.success,
                        inactiveTrackColor: Colors.grey,
                        inactiveThumbColor: Colors.red,
                        onChanged: controller.toggleShopOpen,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Background Image with Opacity
                      ClipRRect(
                        borderRadius: BorderRadiusDirectional.only(
                          bottomEnd: Radius.circular(0),
                          bottomStart: Radius.circular(0),
                        ),
                        child:
                            shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                                ? CachedNetworkImage(
                                  imageUrl:
                                      shop.shopLogo ??
                                      "https://images.pexels.com/photos/135620/pexels-photo-135620.jpeg?cs=srgb&dl=pexels-shattha-pilabut-38930-135620.jpg&fm=jpg",
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                  placeholder:
                                      (_, __) => Container(
                                        color: Colors.grey.shade50,
                                        child: Center(
                                          child: Image.asset(
                                            "assets/img/logo.png",

                                            fit: BoxFit.contain,
                                            opacity: AlwaysStoppedAnimation(
                                              0.1,
                                            ),
                                          ),
                                        ),
                                      ),
                                  errorWidget:
                                      (_, __, ___) => Container(
                                        color: Colors.grey.shade50,
                                        child: Center(
                                          child: Image.asset(
                                            "assets/img/logo.png",

                                            fit: BoxFit.contain,

                                            opacity: AlwaysStoppedAnimation(
                                              0.1,
                                            ),
                                          ),
                                        ),
                                      ),
                                )
                                : Container(
                                  color: Colors.grey.shade50,
                                  child: Center(
                                    child: Image.asset(
                                      "assets/img/logo.png",
                                      width: 60,
                                      height: 60,
                                      opacity: AlwaysStoppedAnimation(0.2),
                                    ),
                                  ),
                                ),
                      ),

                      // Content Overlay
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(0),
                          ),
                          // gradient: LinearGradient(
                          //   begin: Alignment.topCenter,
                          //   end: Alignment.bottomCenter,
                          //   colors: [
                          //     Colors.transparent,
                          //     Colors.black.withOpacity(0.7),
                          //   ],
                          //   stops: const [0.5, 1.0],
                          // ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.7), // Dark at top
                              Colors.transparent, // Fade to clear
                              Colors.transparent, // Clear in middle
                              Colors.black.withOpacity(
                                0.7,
                              ), // Dark at bottom again
                            ],
                            stops: const [0.001, 0.4, 0.1, 1.0],
                          ),
                        ),
                        padding: EdgeInsets.all(size.width * 0.02),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Spacer(),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,

                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.start,

                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Shop Status Toggle
                                      _modernInfoRow(
                                        "Phone",
                                        Icons.phone,
                                        shop.shopPhone ?? "Not added",
                                        Colors.white,
                                      ),
                                      SizedBox(height: 2),

                                      _modernInfoRow(
                                        "Email",
                                        Icons.email_outlined,
                                        shop.email ?? "Not added",
                                        Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,

                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,

                                        children: [
                                          Icon(
                                            controller.isShopOpen.value
                                                ? Icons.store_outlined
                                                : Icons
                                                    .store_mall_directory_outlined,
                                            size: 18,
                                            color:
                                                controller.isShopOpen.value
                                                    ? Colors.white
                                                    : Colors.white,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            controller.isShopOpen.value
                                                ? "Shop is Open"
                                                : "Shop is Closed",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color:
                                                  controller.isShopOpen.value
                                                      ? Colors.white
                                                      : Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 2),
                                      if (controller
                                          .nextOpenTime
                                          .value
                                          .isNotEmpty)
                                        Text(
                                          controller.nextOpenTime.value,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 5,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                shop.shopVerified == true
                                    ? Colors.green
                                    : Colors.orange,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                shop.shopVerified == true
                                    ? Icons.verified
                                    : Icons.info_outline,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                shop.shopVerified == true
                                    ? "Verify"
                                    : "Not Verify",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 8,
                                ),
                              ),
                            ],
                          ),
                        ),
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

  // Modern Info Row
  Widget _modernInfoRow(
    String label,
    IconData icon,
    String value,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 10,
            color: Colors.white,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10),
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "No banners added yet",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.8,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                                'banners': FieldValue.arrayRemove([imageUrl]),
                              });

                          // 3. Update local state
                          controller.banners.removeWhere(
                            (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Image.asset(
                                "assets/img/logo.png", // Your app logo

                                fit: BoxFit.cover,
                                opacity: const AlwaysStoppedAnimation(0.6),
                              ),
                            ),
                          ),
                      errorWidget:
                          (context, url, error) => Container(
                            color: Colors.grey.shade200,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    color: Colors.grey.shade600,
                                    size: 32,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Failed to load",
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts =
          controller.recentProducts
              .where((p) => (p.isSpecialItem == true) && (p.isDeleted != true))
              .toList();

      if (specialProducts.isEmpty) {
        return Container(
          height: 150, // Slightly taller for better empty state
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Center(
            child: Text(
              "No special products yet",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Filter out deleted products
      final activeProducts =
          controller.recentProducts.where((p) => p.isDeleted != true).toList();

      if (activeProducts.isEmpty) {
        return Column(
          children: [
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Center(
                child: Text(
                  "No products yet",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 05,
            crossAxisSpacing: 0,
            childAspectRatio: 0.55,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId =
        product.productId ?? ''; // Ensure product has unique ID

    return Obx(() {
      final isSelected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (LongPressStartDetails details) {
          // Capture the exact position of long press
          // THIS IS SAFE — globalPosition is always valid
          HapticFeedback.mediumImpact(); // Add this at the top
          final Offset tapPosition = details.globalPosition;

          // Only show context menu if NOT in selection mode
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(context, product, productId, tapPosition);
          } else {
            // If already in selection mode, just toggle selection
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
                isSelected
                    ? Border.all(color: AppColors.primary, width: 0.5)
                    : null,
            boxShadow:
                isSelected
                    ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 2,
                      ),
                    ]
                    : null,
          ),
          child: Card(
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Product Image Section
                  Expanded(
                    flex: 6,
                    child: Stack(
                      children: [
                        // Main Product Image
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: Container(
                            width: double.infinity,
                            color: Colors.white,
                            child: CachedNetworkImage(
                              imageUrl: product.mainImage ?? '',
                              fit: BoxFit.contain,
                              placeholder:
                                  (_, __) => Container(
                                    color: Colors.grey.shade100,
                                    child: Center(
                                      child: Icon(
                                        Icons.image_outlined,
                                        color: Colors.grey.shade400,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                              errorWidget:
                                  (_, __, ___) => Container(
                                    color: Colors.grey.shade100,
                                    child: Center(
                                      child: Icon(
                                        Icons.broken_image_outlined,
                                        color: Colors.grey.shade400,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),

                        // Special Item Badge
                        if (product.isSpecialItem == true)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amber.shade600,
                                    Colors.amber.shade400,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.4),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Stock Status Badge
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(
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
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 6,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Product Details Section
                  Expanded(
                    flex: 4,

                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightPrimary,
                        borderRadius: BorderRadius.only(
                          bottomRight: Radius.circular(10),
                          bottomLeft: Radius.circular(10),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Product Name
                            Flexible(
                              child: Center(
                                child: Text(
                                  product.productName ?? 'Unnamed Product',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),

                            SizedBox(height: 6),

                            // Price Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Selling Price
                                Flexible(
                                  child: Text(
                                    '₹${product.generalAttributes?['sellingPrice'] ?? '0'}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),

                                // View Details Icon
                                Container(
                                  padding: EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 10,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    });
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                color: Colors.white,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(size.width * 0.04),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(10),
                        bottomRight: Radius.circular(10),
                      ),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.wallet),
            title: const Text("Plans & Recharges"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(
                () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
              );
            },
          ),
        ),

        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
    BuildContext context,
    dynamic product,
    String productId,
    Offset tapPosition, // The position where user long-pressed
  ) {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                    "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
                  currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
                  currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                            "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                              currentSpecial
                                  ? Colors.orange.shade700
                                  : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                  (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                    "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                  (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),

        ///  Category implementation
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                        isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products =
          controller.recentProducts
              .where(
                (p) =>
                    (p.categories?.contains(category) ?? false) &&
                    (p.isDeleted != true),
              )
              .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  /* List<Widget> _buildCategorySlivers(Size size) {
    final List<String> productCategories = [
      /* "special",
      "featured",
      "discount",
      "recommended",
      "new",*/
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];
    return productCategories.map((category) {
      return SliverStickyHeader(
        header: _buildStickySectionHeader(
          title: category.capitalizeFirst ?? "",
          child: TextButton.icon(
            onPressed: controller.openAddProduct,
            icon: const Icon(Icons.add, size: 16),
            label: const Text("Add Product", style: TextStyle(fontSize: 12)),
          ),
        ),

        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryProductsSection(size, category),

              SizedBox(height: size.height * 0.02),
            ],
          ),
        ),
      );
    }).toList();
  }*/

  List<Widget> _buildCategorySlivers(Size size) {
    final List<String> productCategories = [
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
          /// 🔍 Check if products exist for this category
          final products = controller.recentProducts.where(
            (p) =>
                (p.categories?.contains(category) ?? false) &&
                (p.isDeleted != true),
          );

          return products.isNotEmpty;
        })
        .map((category) {
          return SliverStickyHeader(
            header: _buildStickySectionHeader(
              title: category.capitalizeFirst ?? "",
              child: TextButton.icon(
                onPressed: controller.openAddProduct,
                icon: const Icon(Icons.add, size: 16),
                label: const Text(
                  "Add Product",
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),

            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCategoryProductsSection(size, category),
                  SizedBox(height: size.height * 0.02),
                ],
              ),
            ),
          );
        })
        .toList();
  }
}*/

/*
// lib/modules/shopkeeper/dashboard/shop_dashboard_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../../widgets/ShopDetailsBottomSheet.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(color: Colors.white, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  static const Color _ink = Color(0xFF14213D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _pageBackground = Color(0xFFF5F7FB);
  static const Color _accent = Color(0xFF2563EB);
  static const Color _accentSoft = Color(0xFFEFF6FF);

  final controller = Get.find<ShopDashboardController>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _pageBackground,
        body: Obx(() {
          if (controller.isLoading.value) return _buildShimmerUI(size);

          final shopData = controller.shop.value;
          if (shopData == null) {
            return _buildEmptyState(
              icon: Icons.storefront_outlined,
              title: "Shop not found",
              subtitle: "We could not load your shop. Pull down to try again.",
            );
          }

          return RefreshIndicator(
            onRefresh: controller.refreshData,
            color: _accent,
            backgroundColor: _surface,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // Main AppBar
                _buildSliverAppBar(context, size, shopData),

                Obx(
                      () => controller.isSelectionMode.value
                      ? _buildNewStickySectionHeader(
                    child: _buildSelectionToolbar(),
                  )
                      : const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
                // === BANNERS SECTION ===
                SliverStickyHeader(
                  header: _buildStickySectionHeader(
                    title: "Banners",
                    child: _sectionAction(
                      label: "Add banner",
                      icon: Icons.add_photo_alternate_outlined,
                      onPressed: () {
                        AddBannerBottomSheet.show(
                          context: context,
                          onSave: (imageUrl) async {
                            controller.refreshData();
                          },
                        );
                      },
                    ),
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBannerSection(size),
                        SizedBox(height: size.height * 0.02),
                      ],
                    ),
                  ),
                ),

                /// Dynamic Category Sections
                ..._buildCategorySlivers(size),

                // === SPECIAL PRODUCTS SECTION ===
                SliverStickyHeader(
                  header: _buildStickySectionHeader(
                    title: "Special Products",
                    child: _sectionAction(
                      label: "Add product",
                      icon: Icons.add_rounded,
                      onPressed: controller.openAddProduct,
                    ),
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSpecialProductsSection(size),
                        SizedBox(height: size.height * 0.02),
                      ],
                    ),
                  ),
                ),

                // === ALL PRODUCTS SECTION ===
                SliverStickyHeader(
                  header: _buildStickySectionHeader(
                    title: controller.allProductLimit > 0
                        ? "All Products  ·  ${controller.totalProducts.value}/${controller.allProductLimit}"
                        : "All Products",
                    child: _sectionAction(
                      label: "Add product",
                      icon: Icons.add_rounded,
                      onPressed: controller.openAddProduct,
                    ),
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _buildAllProductsSection(size),
                  ),
                ),

                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStickySectionHeader({
    required String title,
    required Widget child,
  }) {
    return Container(
      height: 66,
      color: _pageBackground.withOpacity(0.98),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: _ink,
                letterSpacing: -0.35,
              ),
            ),
          ),
          const SizedBox(width: 10),
          child,
        ],
      ),
    );
  }

  Widget _sectionAction({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: _accent,
        backgroundColor: _accentSoft,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        minimumSize: const Size(0, 38),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildSelectionToolbar() {
    return Container(
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: "Close selection",
            icon: const Icon(Icons.close_rounded, color: _ink),
            onPressed: controller.clearSelection,
          ),
          Expanded(
            child: Text(
              "${controller.selectedProductIds.length} selected",
              style: const TextStyle(color: _ink, fontWeight: FontWeight.w800),
            ),
          ),
          _selectionAction(
            icon: Icons.copy_all_outlined,
            tooltip: "Copy",
            onPressed: controller.copySelected,
          ),
          _selectionAction(
            icon: Icons.star_outline_rounded,
            tooltip: "Toggle special",
            onPressed: controller.toggleSpecialForSelected,
          ),
          _selectionAction(
            icon: Icons.delete_outline_rounded,
            tooltip: "Delete",
            color: const Color(0xFFDC2626),
            onPressed: controller.deleteSelected,
          ),
        ],
      ),
    );
  }

  Widget _selectionAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color color = _ink,
  }) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: color, size: 21),
      onPressed: onPressed,
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Size size, ShopModel shop) {
    return Obx(() {
      return SliverAppBar(
        expandedHeight: controller.isSearchOpen.value ? 68 : 390,
        toolbarHeight: 64,
        floating: false,
        pinned: true,
        snap: false,
        backgroundColor:
        controller.isSearchOpen.value ? _surface : const Color(0xFF12213D),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: controller.isSearchOpen.value
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        elevation: 0,
        // Optional: subtle shadow when collapsed
        shadowColor: Colors.black.withOpacity(0.16),
        leading:
        controller.isSearchOpen.value
            ? null
            : LayoutBuilder(
          builder: (context, constraints) {
            final settings =
            context
                .dependOnInheritedWidgetOfExactType<
                FlexibleSpaceBarSettings
            >();
            // If somehow settings are not available, default to showing leading (safe)
            final bool isCollapsed =
            settings == null
                ? true
                : settings.currentExtent <= settings.minExtent + 10;

            return AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 200),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: isCollapsed
                    ? buildCircularAvatarWithCyanBorder(
                  imageUrl: shop.shopLogo ?? '',
                  radius: 20,
                )
                    : Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Image.asset("assets/img/logo.png"),
                ),
              ),
            );
          },
        ),
        titleSpacing: 0,

        title:
        controller.isSearchOpen.value
            ? Padding(
          padding: const EdgeInsets.only(left: 10, right: 4),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: controller.searchController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: "Search your products",
                prefixIcon: Icon(Icons.search_rounded, size: 21),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 13),
                hintStyle: TextStyle(color: _muted, fontSize: 14),
              ),
              style: const TextStyle(color: _ink, fontSize: 14),
            ),
          ),
        )
            : LayoutBuilder(
          builder: (context, constraints) {
            final settings =
            context
                .dependOnInheritedWidgetOfExactType<
                FlexibleSpaceBarSettings
            >();
            final bool isCollapsed =
            settings == null
                ? true
                : settings.currentExtent <= settings.minExtent + 10;

            return AnimatedOpacity(
              opacity: isCollapsed ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: SafeArea(
                child: Container(
                  color: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 5,
                  ), // match leading/actions spacing
                  child: ListTile(
                    minTileHeight: 0,
                    leading: null,
                    horizontalTitleGap: 0,
                    minLeadingWidth: 0,
                    title: Text(
                      shop.shopName ?? "My Shop",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0,
                      ),
                    ),
                    subtitle: Text(
                      shop.subCategory!,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            );
          },
        ),

        actions:
        controller.isSearchOpen.value
            ? [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: _ink),
            onPressed: () {
              controller.isSearchOpen.value = false;
              controller.searchController.clear();
            },
          ),
        ]
            : [
          TextButton.icon(
            icon: const Icon(Icons.storefront_rounded, size: 18),
            label: const Text(
              "Customer mode",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11),
            ),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.white.withOpacity(0.14),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              minimumSize: const Size(0, 38),
            ),
            onPressed:
                () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
          ),
          IconButton(
            tooltip: "Product Enquiries",
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: Colors.white,
            ),
            onPressed: () {
              Get.toNamed(AppRoutes.productEnquiriesScreen);
            },
          ),
          IconButton(
            icon: const Icon(Icons.search_rounded, color: Colors.white),
            onPressed: () {
              controller.isSearchOpen.value = true;
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: Colors.white,
            ),
            onPressed: () {
              _showMenuPopup(context);
            },
          ),
        ],

        flexibleSpace:
        controller.isSearchOpen.value
            ? null
            : FlexibleSpaceBar(
          background: SafeArea(
            child: _buildShopHeader(shop, size, context),
          ),
        ),
      );
    });
  }

  Widget buildCircularAvatarWithCyanBorder({
    required String imageUrl,
    double radius = 30,
    double borderWidth = 2,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF60A5FA), Color(0xFF2DD4BF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: CircleAvatar(
          radius: radius - borderWidth,
          backgroundImage: imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
          backgroundColor: const Color(0xFFE2E8F0),
          child: imageUrl.isEmpty
              ? Icon(
            Icons.storefront_rounded,
            size: radius,
            color: _muted,
          )
              : null,
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop, Size size, BuildContext context) {
    return GestureDetector(
      onTap: () {
        ShopDetailsBottomSheet.show(context, shop);
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          72,
          16,
          12,
        ),
        child: Card(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.28)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withOpacity(0.20),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: _surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: ListTile(
                    leading: buildCircularAvatarWithCyanBorder(
                      imageUrl: shop.shopLogo ?? '',
                      radius: 27,
                    ),
                    title: Text(
                      shop.shopName ?? "My Shop",
                      maxLines: 1,
                      style: const TextStyle(
                        overflow: TextOverflow.ellipsis,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        letterSpacing: -0.5,
                      ),
                    ),
                    subtitle: Text(
                      shop.subCategory ?? "Your shop",
                      style: TextStyle(
                        fontSize: 12,
                        color: _muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                    trailing: Transform.scale(
                      scale: 0.85,
                      child: Switch(
                        trackOutlineColor:
                        const WidgetStatePropertyAll(Colors.transparent),
                        value: controller.isShopOpen.value,
                        activeColor: AppColors.white,
                        activeTrackColor: AppColors.success,
                        inactiveTrackColor: const Color(0xFFE2E8F0),
                        inactiveThumbColor: const Color(0xFF94A3B8),
                        onChanged: controller.toggleShopOpen,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Background Image with Opacity
                      ClipRRect(
                        borderRadius: const BorderRadiusDirectional.only(
                          bottomEnd: Radius.circular(24),
                          bottomStart: Radius.circular(24),
                        ),
                        child:
                        shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                            ? CachedNetworkImage(
                          imageUrl:
                          shop.shopLogo ??
                              "https://images.pexels.com/photos/135620/pexels-photo-135620.jpeg?cs=srgb&dl=pexels-shattha-pilabut-38930-135620.jpg&fm=jpg",
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          placeholder:
                              (_, __) => Container(
                            color: Colors.grey.shade50,
                            child: Center(
                              child: Image.asset(
                                "assets/img/logo.png",

                                fit: BoxFit.contain,
                                opacity: AlwaysStoppedAnimation(
                                  0.1,
                                ),
                              ),
                            ),
                          ),
                          errorWidget:
                              (_, __, ___) => Container(
                            color: Colors.grey.shade50,
                            child: Center(
                              child: Image.asset(
                                "assets/img/logo.png",

                                fit: BoxFit.contain,

                                opacity: AlwaysStoppedAnimation(
                                  0.1,
                                ),
                              ),
                            ),
                          ),
                        )
                            : Container(
                          color: Colors.grey.shade50,
                          child: Center(
                            child: Image.asset(
                              "assets/img/logo.png",
                              width: 60,
                              height: 60,
                              opacity: AlwaysStoppedAnimation(0.2),
                            ),
                          ),
                        ),
                      ),

                      // Content Overlay
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(24),
                          ),
                          // gradient: LinearGradient(
                          //   begin: Alignment.topCenter,
                          //   end: Alignment.bottomCenter,
                          //   colors: [
                          //     Colors.transparent,
                          //     Colors.black.withOpacity(0.7),
                          //   ],
                          //   stops: const [0.5, 1.0],
                          // ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.7), // Dark at top
                              Colors.transparent, // Fade to clear
                              Colors.transparent, // Clear in middle
                              Colors.black.withOpacity(
                                0.7,
                              ), // Dark at bottom again
                            ],
                            stops: const [0.0, 0.34, 0.62, 1.0],
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Spacer(),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,

                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.start,

                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      // Shop Status Toggle
                                      _modernInfoRow(
                                        "Phone",
                                        Icons.phone,
                                        shop.shopPhone ?? "Not added",
                                        Colors.white,
                                      ),
                                      SizedBox(height: 2),

                                      _modernInfoRow(
                                        "Email",
                                        Icons.email_outlined,
                                        shop.email ?? "Not added",
                                        Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,

                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.end,

                                        children: [
                                          Icon(
                                            controller.isShopOpen.value
                                                ? Icons.store_outlined
                                                : Icons
                                                .store_mall_directory_outlined,
                                            size: 18,
                                            color:
                                            controller.isShopOpen.value
                                                ? Colors.white
                                                : Colors.white,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            controller.isShopOpen.value
                                                ? "Shop is Open"
                                                : "Shop is Closed",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color:
                                              controller.isShopOpen.value
                                                  ? Colors.white
                                                  : Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 2),
                                      if (controller
                                          .nextOpenTime
                                          .value
                                          .isNotEmpty)
                                        Text(
                                          controller.nextOpenTime.value,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 5,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                            shop.shopVerified == true
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFF59E0B),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                shop.shopVerified == true
                                    ? Icons.verified
                                    : Icons.info_outline,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                shop.shopVerified == true
                                    ? "Verified"
                                    : "Unverified",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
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

  // Modern Info Row
  Widget _modernInfoRow(
      String label,
      IconData icon,
      String value,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withOpacity(0.38),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 9,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            height: 164,
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _accentSoft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      size: 24,
                      color: _accent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Create your first banner",
                    style: TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Promote an offer or a newly arrived product",
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(left: 16),
        child: SizedBox(
          height: 174,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.82,
                margin: const EdgeInsets.only(right: 14, bottom: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withOpacity(0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                            'banners': FieldValue.arrayRemove([imageUrl]),
                          });

                          // 3. Update local state
                          controller.banners.removeWhere(
                                (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/img/logo.png", // Your app logo

                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.6),
                          ),
                        ),
                      ),
                      errorWidget:
                          (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.grey.shade600,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Failed to load",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts =
      controller.recentProducts
          .where((p) => (p.isSpecialItem == true) && (p.isDeleted != true))
          .toList();

      if (specialProducts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildEmptyState(
            icon: Icons.star_outline_rounded,
            title: "No special products yet",
            subtitle: "Long-press a product and mark it as special.",
            height: 158,
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: SizedBox(
          height: 400, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Filter out deleted products
      final activeProducts =
      controller.recentProducts.where((p) => p.isDeleted != true).toList();

      if (activeProducts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildEmptyState(
            icon: Icons.inventory_2_outlined,
            title: "Your catalogue is empty",
            subtitle: "Add your first product to start building your shop.",
            height: 210,
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40, top: 2),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: size.width >= 900
                ? 4
                : size.width >= 600
                ? 3
                : 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: size.width >= 600 ? 0.72 : 0.68,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId = product.productId ?? '';

    return Obx(() {
      final bool isSelected = controller.selectedProductIds.contains(productId);
      final bool inStock = product.generalAttributes?['inStock'] == true;
      final String price =
          product.generalAttributes?['sellingPrice']?.toString() ?? '0';

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (details) {
          HapticFeedback.mediumImpact();
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(
              context,
              product,
              productId,
              details.globalPosition,
            );
          } else {
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? _accent : const Color(0xFFE2E8F0),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? _accent.withOpacity(0.18)
                    : const Color(0xFF0F172A).withOpacity(0.07),
                blurRadius: isSelected ? 14 : 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 62,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: const Color(0xFFF8FAFC),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Color(0xFFCBD5E1),
                              size: 34,
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFFCBD5E1),
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _productBadge(
                        label: inStock ? 'In stock' : 'Out of stock',
                        foreground: inStock
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB91C1C),
                        background: inStock
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEE2E2),
                      ),
                    ),
                    if (product.isSpecialItem == true)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFB020), Color(0xFFF97316)],
                            ),
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF59E0B).withOpacity(0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    if (isSelected)
                      Positioned.fill(
                        child: ColoredBox(
                          color: _accent.withOpacity(0.08),
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              margin: const EdgeInsets.all(8),
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                color: _accent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 38,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.productName ?? 'Unnamed product',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '₹$price',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _accent,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: _accentSoft,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(
                              Icons.arrow_outward_rounded,
                              size: 15,
                              color: _accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _productBadge({
    required String label,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 8,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    double? height,
  }) {
    final content = Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: height == null ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _accentSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: _accent, size: 25),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );

    if (height != null) return content;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: content,
      ),
    );
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE2E8F0),
      highlightColor: const Color(0xFFF8FAFC),
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                color: Colors.white,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.wallet),
            title: const Text("Plans & Recharges"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(
                    () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
              );
            },
          ),
        ),

        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
      BuildContext context,
      dynamic product,
      String productId,
      Offset tapPosition, // The position where user long-pressed
      ) {
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                        "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
              currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
              currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                        "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                          currentSpecial
                              ? Colors.orange.shade700
                              : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                      (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                        "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                      (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),

        ///  Category implementation
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products =
      controller.recentProducts
          .where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      )
          .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  List<Widget> _buildCategorySlivers(Size size) {
    const productCategories = <String>[
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
      final products = controller.recentProducts.where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      );
      return products.isNotEmpty;
    })
        .map((category) {
      return SliverStickyHeader(
        header: _buildStickySectionHeader(
          title: _categoryTitle(category),
          child: _sectionAction(
            label: "Add product",
            icon: Icons.add_rounded,
            onPressed: controller.openAddProduct,
          ),
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryProductsSection(size, category),
              SizedBox(height: size.height * 0.02),
            ],
          ),
        ),
      );
    })
        .toList();
  }

  String _categoryTitle(String category) {
    const labels = <String, String>{
      "newInArea": "Newly Known",
      "premium": "Premium",
      "recommended": "Recommended",
      "trending": "Trending",
    };
    return labels[category] ?? category.capitalizeFirst ?? category;
  }
}
*/
/*
// lib/modules/shopkeeper/dashboard/shop_dashboard_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../../widgets/ShopDetailsBottomSheet.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(color: Colors.transparent, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  static const Color _ink = Color(0xFF14213D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _pageBackground = Color(0xFFEFF7FF);
  static const Color _accent = Color(0xFF356DF3);
  static const Color _accentSoft = Color(0xFFDDEBFF);
  static const Color _crystalCyan = Color(0xFF73E6FF);
  static const Color _crystalViolet = Color(0xFFA78BFA);

  final controller = Get.find<ShopDashboardController>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFDCEEFF),
              Color(0xFFF2EDFF),
              Color(0xFFE6FBF8),
              Color(0xFFF7FAFF),
            ],
            stops: [0.0, 0.34, 0.68, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -75,
              child: _crystalOrb(
                size: 220,
                colors: const [_crystalCyan, _crystalViolet],
              ),
            ),
            Positioned(
              top: 520,
              left: -105,
              child: _crystalOrb(
                size: 245,
                colors: const [Color(0xFF8CE8DA), _crystalCyan],
              ),
            ),
            Positioned(
              bottom: 90,
              right: -110,
              child: _crystalOrb(
                size: 260,
                colors: const [_crystalViolet, Color(0xFFFFB7E8)],
              ),
            ),
            Scaffold(
              backgroundColor: Colors.transparent,
              body: Obx(() {
                if (controller.isLoading.value) return _buildShimmerUI(size);

                final shopData = controller.shop.value;
                if (shopData == null) {
                  return _buildEmptyState(
                    icon: Icons.storefront_outlined,
                    title: "Shop not found",
                    subtitle: "We could not load your shop. Pull down to try again.",
                  );
                }

                return RefreshIndicator(
                  onRefresh: controller.refreshData,
                  color: _accent,
                  backgroundColor: _surface,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      // Main AppBar
                      _buildSliverAppBar(context, size, shopData),

                      Obx(
                            () => controller.isSelectionMode.value
                            ? _buildNewStickySectionHeader(
                          child: _buildSelectionToolbar(),
                        )
                            : const SliverToBoxAdapter(child: SizedBox.shrink()),
                      ),
                      // === BANNERS SECTION ===
                      SliverStickyHeader(
                        header: _buildStickySectionHeader(
                          title: "Banners",
                          child: _sectionAction(
                            label: "Add banner",
                            icon: Icons.add_photo_alternate_outlined,
                            onPressed: () {
                              AddBannerBottomSheet.show(
                                context: context,
                                onSave: (imageUrl) async {
                                  controller.refreshData();
                                },
                              );
                            },
                          ),
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildBannerSection(size),
                              SizedBox(height: size.height * 0.02),
                            ],
                          ),
                        ),
                      ),

                      /// Dynamic Category Sections
                      ..._buildCategorySlivers(size),

                      // === SPECIAL PRODUCTS SECTION ===
                      SliverStickyHeader(
                        header: _buildStickySectionHeader(
                          title: "Special Products",
                          child: _sectionAction(
                            label: "Add product",
                            icon: Icons.add_rounded,
                            onPressed: controller.openAddProduct,
                          ),
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildSpecialProductsSection(size),
                              SizedBox(height: size.height * 0.02),
                            ],
                          ),
                        ),
                      ),

                      // === ALL PRODUCTS SECTION ===
                      SliverStickyHeader(
                        header: _buildStickySectionHeader(
                          title: "All Products  ·  ${controller.totalProducts.value}/${controller.allProductLimit}${controller.isFreeProductPlan ? ' free' : ''}",
                          child: _sectionAction(
                            label: "Add product",
                            icon: Icons.add_rounded,
                            onPressed: controller.openAddProduct,
                          ),
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _buildAllProductsSection(size),
                        ),
                      ),

                      // Bottom padding
                      const SliverToBoxAdapter(child: SizedBox(height: 80)),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _crystalOrb({
    required double size,
    required List<Color> colors,
  }) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [
              Colors.white.withOpacity(0.74),
              colors.first.withOpacity(0.32),
              colors.last.withOpacity(0.16),
              Colors.transparent,
            ],
            stops: const [0.0, 0.32, 0.70, 1.0],
          ),
          border: Border.all(color: Colors.white.withOpacity(0.46)),
          boxShadow: [
            BoxShadow(
              color: colors.first.withOpacity(0.24),
              blurRadius: 48,
              spreadRadius: 4,
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _crystalDecoration({
    double radius = 20,
    Color tint = _crystalCyan,
    Color? borderColor,
    double borderWidth = 1.2,
    bool elevated = true,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.90),
          Colors.white.withOpacity(0.58),
          tint.withOpacity(0.16),
        ],
        stops: const [0.0, 0.58, 1.0],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withOpacity(0.92),
        width: borderWidth,
      ),
      boxShadow: elevated
          ? [
        BoxShadow(
          color: const Color(0xFF4467A8).withOpacity(0.13),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: Colors.white.withOpacity(0.72),
          blurRadius: 5,
          offset: const Offset(-2, -2),
        ),
      ]
          : null,
    );
  }

  Widget _buildStickySectionHeader({
    required String title,
    required Widget child,
  }) {
    return Container(
      height: 66,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.92),
            const Color(0xFFE8F4FF).withOpacity(0.82),
            const Color(0xFFF1ECFF).withOpacity(0.78),
          ],
        ),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.92)),
          bottom: BorderSide(color: Colors.white.withOpacity(0.88)),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5270A3).withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_crystalCyan, _accent, _crystalViolet],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(99),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.30),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: _ink,
                letterSpacing: -0.35,
              ),
            ),
          ),
          const SizedBox(width: 10),
          child,
        ],
      ),
    );
  }

  Widget _sectionAction({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.92),
            _crystalCyan.withOpacity(0.20),
            _crystalViolet.withOpacity(0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withOpacity(0.95)),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: _accent,
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          minimumSize: const Size(0, 38),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionToolbar() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.94),
            _crystalCyan.withOpacity(0.17),
            _crystalViolet.withOpacity(0.12),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.95)),
        ),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: "Close selection",
            icon: const Icon(Icons.close_rounded, color: _ink),
            onPressed: controller.clearSelection,
          ),
          Expanded(
            child: Text(
              "${controller.selectedProductIds.length} selected",
              style: const TextStyle(color: _ink, fontWeight: FontWeight.w800),
            ),
          ),
          _selectionAction(
            icon: Icons.copy_all_outlined,
            tooltip: "Copy",
            onPressed: controller.copySelected,
          ),
          _selectionAction(
            icon: Icons.star_outline_rounded,
            tooltip: "Toggle special",
            onPressed: controller.toggleSpecialForSelected,
          ),
          _selectionAction(
            icon: Icons.delete_outline_rounded,
            tooltip: "Delete",
            color: const Color(0xFFDC2626),
            onPressed: controller.deleteSelected,
          ),
        ],
      ),
    );
  }

  Widget _selectionAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color color = _ink,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.50),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withOpacity(0.82)),
      ),
      child: IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, color: color, size: 20),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Size size, ShopModel shop) {
    return Obx(() {
      return SliverAppBar(
        expandedHeight: controller.isSearchOpen.value ? 68 : 390,
        toolbarHeight: 64,
        floating: false,
        pinned: true,
        snap: false,
        backgroundColor:
        controller.isSearchOpen.value
            ? const Color(0xFFEAF5FF)
            : const Color(0xFF233B78),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: controller.isSearchOpen.value
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        elevation: 0,
        shadowColor: _accent.withOpacity(0.22),
        leading:
        controller.isSearchOpen.value
            ? null
            : LayoutBuilder(
          builder: (context, constraints) {
            final settings =
            context
                .dependOnInheritedWidgetOfExactType<
                FlexibleSpaceBarSettings
            >();
            // If somehow settings are not available, default to showing leading (safe)
            final bool isCollapsed =
            settings == null
                ? true
                : settings.currentExtent <= settings.minExtent + 10;

            return AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 200),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: isCollapsed
                    ? buildCircularAvatarWithCyanBorder(
                  imageUrl: shop.shopLogo ?? '',
                  radius: 20,
                )
                    : Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.32),
                        _crystalCyan.withOpacity(0.16),
                        _crystalViolet.withOpacity(0.14),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.46),
                    ),
                  ),
                  child: Image.asset("assets/img/logo.png"),
                ),
              ),
            );
          },
        ),
        titleSpacing: 0,

        title:
        controller.isSearchOpen.value
            ? Padding(
          padding: const EdgeInsets.only(left: 10, right: 4),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.94),
                  _crystalCyan.withOpacity(0.16),
                  _crystalViolet.withOpacity(0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: TextField(
              controller: controller.searchController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: "Search your products",
                prefixIcon: Icon(Icons.search_rounded, size: 21),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 13),
                hintStyle: TextStyle(color: _muted, fontSize: 14),
              ),
              style: const TextStyle(color: _ink, fontSize: 14),
            ),
          ),
        )
            : LayoutBuilder(
          builder: (context, constraints) {
            final settings =
            context
                .dependOnInheritedWidgetOfExactType<
                FlexibleSpaceBarSettings
            >();
            final bool isCollapsed =
            settings == null
                ? true
                : settings.currentExtent <= settings.minExtent + 10;

            return AnimatedOpacity(
              opacity: isCollapsed ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: SafeArea(
                child: Container(
                  color: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 5,
                  ), // match leading/actions spacing
                  child: ListTile(
                    minTileHeight: 0,
                    leading: null,
                    horizontalTitleGap: 0,
                    minLeadingWidth: 0,
                    title: Text(
                      shop.shopName ?? "My Shop",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0,
                      ),
                    ),
                    subtitle: Text(
                      shop.subCategory!,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            );
          },
        ),

        actions:
        controller.isSearchOpen.value
            ? [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: _ink),
            onPressed: () {
              controller.isSearchOpen.value = false;
              controller.searchController.clear();
            },
          ),
        ]
            : [
          TextButton.icon(
            icon: const Icon(Icons.storefront_rounded, size: 18),
            label: const Text(
              "Customer mode",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11),
            ),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.white.withOpacity(0.18),
              side: BorderSide(color: Colors.white.withOpacity(0.30)),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              minimumSize: const Size(0, 38),
            ),
            onPressed:
                () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
          ),
          IconButton(
            tooltip: "Product Enquiries",
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: Colors.white,
            ),
            onPressed: () {
              Get.toNamed(AppRoutes.productEnquiriesScreen);
            },
          ),
          IconButton(
            icon: const Icon(Icons.search_rounded, color: Colors.white),
            onPressed: () {
              controller.isSearchOpen.value = true;
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.more_vert_rounded,
              color: Colors.white,
            ),
            onPressed: () {
              _showMenuPopup(context);
            },
          ),
        ],

        flexibleSpace:
        controller.isSearchOpen.value
            ? null
            : FlexibleSpaceBar(
          background: SafeArea(
            child: _buildShopHeader(shop, size, context),
          ),
        ),
      );
    });
  }

  Widget buildCircularAvatarWithCyanBorder({
    required String imageUrl,
    double radius = 30,
    double borderWidth = 2,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFF60A5FA), Color(0xFF2DD4BF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: CircleAvatar(
          radius: radius - borderWidth,
          backgroundImage: imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
          backgroundColor: const Color(0xFFE2E8F0),
          child: imageUrl.isEmpty
              ? Icon(
            Icons.storefront_rounded,
            size: radius,
            color: _muted,
          )
              : null,
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop, Size size, BuildContext context) {
    return GestureDetector(
      onTap: () {
        ShopDetailsBottomSheet.show(context, shop);
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          72,
          16,
          12,
        ),
        child: Card(
          elevation: 0,
          color: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            decoration: _crystalDecoration(
              radius: 24,
              tint: _crystalViolet,
              borderWidth: 1.5,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: Colors.white.withOpacity(0.76),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: ListTile(
                    leading: buildCircularAvatarWithCyanBorder(
                      imageUrl: shop.shopLogo ?? '',
                      radius: 27,
                    ),
                    title: Text(
                      shop.shopName ?? "My Shop",
                      maxLines: 1,
                      style: const TextStyle(
                        overflow: TextOverflow.ellipsis,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        letterSpacing: -0.5,
                      ),
                    ),
                    subtitle: Text(
                      shop.subCategory ?? "Your shop",
                      style: TextStyle(
                        fontSize: 12,
                        color: _muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                    trailing: Transform.scale(
                      scale: 0.85,
                      child: Switch(
                        trackOutlineColor:
                        const WidgetStatePropertyAll(Colors.transparent),
                        value: controller.isShopOpen.value,
                        activeColor: AppColors.white,
                        activeTrackColor: AppColors.success,
                        inactiveTrackColor: const Color(0xFFE2E8F0),
                        inactiveThumbColor: const Color(0xFF94A3B8),
                        onChanged: controller.toggleShopOpen,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Background Image with Opacity
                      ClipRRect(
                        borderRadius: const BorderRadiusDirectional.only(
                          bottomEnd: Radius.circular(24),
                          bottomStart: Radius.circular(24),
                        ),
                        child:
                        shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                            ? CachedNetworkImage(
                          imageUrl:
                          shop.shopLogo ??
                              "https://images.pexels.com/photos/135620/pexels-photo-135620.jpeg?cs=srgb&dl=pexels-shattha-pilabut-38930-135620.jpg&fm=jpg",
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          placeholder:
                              (_, __) => Container(
                            color: Colors.grey.shade50,
                            child: Center(
                              child: Image.asset(
                                "assets/img/logo.png",

                                fit: BoxFit.contain,
                                opacity: AlwaysStoppedAnimation(
                                  0.1,
                                ),
                              ),
                            ),
                          ),
                          errorWidget:
                              (_, __, ___) => Container(
                            color: Colors.grey.shade50,
                            child: Center(
                              child: Image.asset(
                                "assets/img/logo.png",

                                fit: BoxFit.contain,

                                opacity: AlwaysStoppedAnimation(
                                  0.1,
                                ),
                              ),
                            ),
                          ),
                        )
                            : Container(
                          color: Colors.grey.shade50,
                          child: Center(
                            child: Image.asset(
                              "assets/img/logo.png",
                              width: 60,
                              height: 60,
                              opacity: AlwaysStoppedAnimation(0.2),
                            ),
                          ),
                        ),
                      ),

                      // Content Overlay
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(24),
                          ),
                          // gradient: LinearGradient(
                          //   begin: Alignment.topCenter,
                          //   end: Alignment.bottomCenter,
                          //   colors: [
                          //     Colors.transparent,
                          //     Colors.black.withOpacity(0.7),
                          //   ],
                          //   stops: const [0.5, 1.0],
                          // ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.7), // Dark at top
                              Colors.transparent, // Fade to clear
                              Colors.transparent, // Clear in middle
                              Colors.black.withOpacity(
                                0.7,
                              ), // Dark at bottom again
                            ],
                            stops: const [0.0, 0.34, 0.62, 1.0],
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Spacer(),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,

                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.start,

                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      // Shop Status Toggle
                                      _modernInfoRow(
                                        "Phone",
                                        Icons.phone,
                                        shop.shopPhone ?? "Not added",
                                        Colors.white,
                                      ),
                                      SizedBox(height: 2),

                                      _modernInfoRow(
                                        "Email",
                                        Icons.email_outlined,
                                        shop.email ?? "Not added",
                                        Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,

                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.end,

                                        children: [
                                          Icon(
                                            controller.isShopOpen.value
                                                ? Icons.store_outlined
                                                : Icons
                                                .store_mall_directory_outlined,
                                            size: 18,
                                            color:
                                            controller.isShopOpen.value
                                                ? Colors.white
                                                : Colors.white,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            controller.isShopOpen.value
                                                ? "Shop is Open"
                                                : "Shop is Closed",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color:
                                              controller.isShopOpen.value
                                                  ? Colors.white
                                                  : Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 2),
                                      if (controller
                                          .nextOpenTime
                                          .value
                                          .isNotEmpty)
                                        Text(
                                          controller.nextOpenTime.value,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 5,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                            shop.shopVerified == true
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFF59E0B),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                shop.shopVerified == true
                                    ? Icons.verified
                                    : Icons.info_outline,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                shop.shopVerified == true
                                    ? "Verified"
                                    : "Unverified",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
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

  // Modern Info Row
  Widget _modernInfoRow(
      String label,
      IconData icon,
      String value,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF10234E).withOpacity(0.58),
            _accent.withOpacity(0.32),
            _crystalCyan.withOpacity(0.18),
          ],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white.withOpacity(0.38)),
        boxShadow: [
          BoxShadow(
            color: _crystalCyan.withOpacity(0.12),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 9,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            height: 164,
            decoration: _crystalDecoration(
              radius: 20,
              tint: _crystalCyan,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withOpacity(0.90),
                          _crystalCyan.withOpacity(0.42),
                          _crystalViolet.withOpacity(0.22),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white),
                      boxShadow: [
                        BoxShadow(
                          color: _accent.withOpacity(0.16),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      size: 24,
                      color: _accent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Create your first banner",
                    style: TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Promote an offer or a newly arrived product",
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(left: 16),
        child: SizedBox(
          height: 174,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.82,
                margin: const EdgeInsets.only(right: 14, bottom: 8),
                decoration: _crystalDecoration(
                  radius: 20,
                  tint: _crystalViolet,
                  borderWidth: 2,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                            'banners': FieldValue.arrayRemove([imageUrl]),
                          });

                          // 3. Update local state
                          controller.banners.removeWhere(
                                (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/img/logo.png", // Your app logo

                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.6),
                          ),
                        ),
                      ),
                      errorWidget:
                          (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.grey.shade600,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Failed to load",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts =
      controller.recentProducts
          .where((p) => (p.isSpecialItem == true) && (p.isDeleted != true))
          .toList();

      if (specialProducts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildEmptyState(
            icon: Icons.star_outline_rounded,
            title: "No special products yet",
            subtitle: "Long-press a product and mark it as special.",
            height: 158,
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: SizedBox(
          height: 400, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Filter out deleted products
      final activeProducts =
      controller.recentProducts.where((p) => p.isDeleted != true).toList();

      if (activeProducts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildEmptyState(
            icon: Icons.inventory_2_outlined,
            title: "Your catalogue is empty",
            subtitle: "Add your first product to start building your shop.",
            height: 210,
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40, top: 2),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: size.width >= 900
                ? 4
                : size.width >= 600
                ? 3
                : 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: size.width >= 600 ? 0.72 : 0.68,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId = product.productId ?? '';

    return Obx(() {
      final bool isSelected = controller.selectedProductIds.contains(productId);
      final bool inStock = product.generalAttributes?['inStock'] == true;
      final String price =
          product.generalAttributes?['sellingPrice']?.toString() ?? '0';

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (details) {
          HapticFeedback.mediumImpact();
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(
              context,
              product,
              productId,
              details.globalPosition,
            );
          } else {
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: _crystalDecoration(
            radius: 18,
            tint: isSelected ? _crystalViolet : _crystalCyan,
            borderColor:
            isSelected ? _accent : Colors.white.withOpacity(0.94),
            borderWidth: isSelected ? 2 : 1.2,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 62,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withOpacity(0.88),
                            const Color(0xFFEAF6FF).withOpacity(0.72),
                            _crystalViolet.withOpacity(0.10),
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Color(0xFFCBD5E1),
                              size: 34,
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFFCBD5E1),
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _productBadge(
                        label: inStock ? 'In stock' : 'Out of stock',
                        foreground: inStock
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB91C1C),
                        background: inStock
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEE2E2),
                      ),
                    ),
                    if (product.isSpecialItem == true)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFB020), Color(0xFFF97316)],
                            ),
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF59E0B).withOpacity(0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    if (isSelected)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _crystalCyan.withOpacity(0.10),
                                _accent.withOpacity(0.14),
                                _crystalViolet.withOpacity(0.14),
                              ],
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              margin: const EdgeInsets.all(8),
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                color: _accent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 38,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.productName ?? 'Unnamed product',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '₹$price',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _accent,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withOpacity(0.88),
                                  _crystalCyan.withOpacity(0.38),
                                  _crystalViolet.withOpacity(0.18),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: Colors.white),
                              boxShadow: [
                                BoxShadow(
                                  color: _accent.withOpacity(0.13),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_outward_rounded,
                              size: 15,
                              color: _accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _productBadge({
    required String label,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withOpacity(0.86), background],
        ),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withOpacity(0.92)),
        boxShadow: [
          BoxShadow(
            color: foreground.withOpacity(0.10),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 8,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    double? height,
  }) {
    final content = Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: _crystalDecoration(
        radius: 20,
        tint: _crystalViolet,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: height == null ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.92),
                  _crystalCyan.withOpacity(0.42),
                  _crystalViolet.withOpacity(0.25),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, color: _accent, size: 25),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );

    if (height != null) return content;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: content,
      ),
    );
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFD9EAFE),
      highlightColor: Colors.white,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            flexibleSpace: Container(
              decoration: _crystalDecoration(
                radius: 24,
                tint: _crystalViolet,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: _crystalDecoration(
                      radius: 20,
                      tint: _crystalCyan,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: _crystalDecoration(
                      radius: 20,
                      tint: _crystalViolet,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: _crystalDecoration(
                      radius: 20,
                      tint: _crystalCyan,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      color: const Color(0xFFF0F7FF),
      shadowColor: _accent.withOpacity(0.18),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.wallet),
            title: const Text("Plans & Recharges"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(
                    () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
              );
            },
          ),
        ),

        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
      BuildContext context,
      dynamic product,
      String productId,
      Offset tapPosition, // The position where user long-pressed
      ) {
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,
      color: const Color(0xFFF0F7FF),
      shadowColor: _accent.withOpacity(0.18),

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                        "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
              currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
              currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                        "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                          currentSpecial
                              ? Colors.orange.shade700
                              : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                      (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                        "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                      (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),

        ///  Category implementation
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products =
      controller.recentProducts
          .where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      )
          .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  List<Widget> _buildCategorySlivers(Size size) {
    const productCategories = <String>[
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
      final products = controller.recentProducts.where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      );
      return products.isNotEmpty;
    })
        .map((category) {
      return SliverStickyHeader(
        header: _buildStickySectionHeader(
          title: _categoryTitle(category),
          child: _sectionAction(
            label: "Add product",
            icon: Icons.add_rounded,
            onPressed: controller.openAddProduct,
          ),
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryProductsSection(size, category),
              SizedBox(height: size.height * 0.02),
            ],
          ),
        ),
      );
    })
        .toList();
  }

  String _categoryTitle(String category) {
    const labels = <String, String>{
      "newInArea": "Newly Known",
      "premium": "Premium",
      "recommended": "Recommended",
      "trending": "Trending",
    };
    return labels[category] ?? category.capitalizeFirst ?? category;
  }
}*/
// lib/modules/shopkeeper/dashboard/shop_dashboard_screen.dart
/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../../widgets/ShopDetailsBottomSheet.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(color: Colors.transparent, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  static const Color _ink = Color(0xFF14213D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _accent = Color(0xFF1976D2);
  static const Color _crystalCyan = Color(0xFF90CAF9);
  static const Color _crystalViolet = Color(0xFF81C784);

  final controller = Get.find<ShopDashboardController>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -75,
              child: _crystalOrb(
                size: 220,
                colors: const [_crystalCyan, Colors.white],
              ),
            ),
            Positioned(
              top: 520,
              left: -105,
              child: _crystalOrb(
                size: 245,
                colors: const [_crystalViolet, _crystalCyan],
              ),
            ),
            Positioned(
              bottom: 90,
              right: -110,
              child: _crystalOrb(
                size: 260,
                colors: const [_crystalCyan, Colors.white],
              ),
            ),
            Scaffold(
              backgroundColor: Colors.transparent,
              body: Obx(() {
                if (controller.isLoading.value) return _buildShimmerUI(size);

                final shopData = controller.shop.value;
                if (shopData == null) {
                  return _buildEmptyState(
                    icon: Icons.storefront_outlined,
                    title: "Shop not found",
                    subtitle: "We could not load your shop. Pull down to try again.",
                  );
                }

                return RefreshIndicator(
                  onRefresh: controller.refreshData,
                  color: _accent,
                  backgroundColor: _surface,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      // Main AppBar
                      _buildSliverAppBar(context, size, shopData),

                      Obx(
                            () => controller.isSelectionMode.value
                            ? _buildNewStickySectionHeader(
                          child: _buildSelectionToolbar(),
                        )
                            : const SliverToBoxAdapter(child: SizedBox.shrink()),
                      ),
                      // === BANNERS SECTION ===
                      SliverStickyHeader(
                        header: _buildStickySectionHeader(
                          title: "Banners",
                          child: _sectionAction(
                            label: "Add banner",
                            icon: Icons.add_photo_alternate_outlined,
                            onPressed: () {
                              AddBannerBottomSheet.show(
                                context: context,
                                onSave: (imageUrl) async {
                                  controller.refreshData();
                                },
                              );
                            },
                          ),
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildBannerSection(size),
                              SizedBox(height: size.height * 0.02),
                            ],
                          ),
                        ),
                      ),

                      /// Dynamic Category Sections
                      ..._buildCategorySlivers(size),

                      // === SPECIAL PRODUCTS SECTION ===
                      SliverStickyHeader(
                        header: _buildStickySectionHeader(
                          title: "Special Products",
                          child: _sectionAction(
                            label: "Add product",
                            icon: Icons.add_rounded,
                            onPressed: controller.openAddProduct,
                          ),
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildSpecialProductsSection(size),
                              SizedBox(height: size.height * 0.02),
                            ],
                          ),
                        ),
                      ),

                      // === ALL PRODUCTS SECTION ===
                      SliverStickyHeader(
                        header: _buildStickySectionHeader(
                          title: "All Products  ·  ${controller.totalProducts.value}/${controller.allProductLimit}${controller.isFreeProductPlan ? ' free' : ''}",
                          child: _sectionAction(
                            label: "Add product",
                            icon: Icons.add_rounded,
                            onPressed: controller.openAddProduct,
                          ),
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _buildAllProductsSection(size),
                        ),
                      ),

                      // Bottom padding
                      const SliverToBoxAdapter(child: SizedBox(height: 80)),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _crystalOrb({
    required double size,
    required List<Color> colors,
  }) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [
              Colors.white.withOpacity(0.74),
              colors.first.withOpacity(0.32),
              colors.last.withOpacity(0.16),
              Colors.transparent,
            ],
            stops: const [0.0, 0.32, 0.70, 1.0],
          ),
          border: Border.all(color: Colors.white.withOpacity(0.46)),
          boxShadow: [
            BoxShadow(
              color: colors.first.withOpacity(0.24),
              blurRadius: 48,
              spreadRadius: 4,
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _crystalDecoration({
    double radius = 20,
    Color tint = _crystalCyan,
    Color? borderColor,
    double borderWidth = 1.5,
    bool elevated = true,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.90),
          Colors.white.withOpacity(0.82),
          tint.withOpacity(0.10),
        ],
        stops: const [0.0, 0.70, 1.0],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withOpacity(0.70),
        width: borderWidth,
      ),
      boxShadow: elevated
          ? [
        BoxShadow(
          color: Colors.black.withOpacity(0.14),
          blurRadius: 24,
          spreadRadius: 1,
          offset: const Offset(0, 8),
        ),
      ]
          : null,
    );
  }

  Widget _buildStickySectionHeader({
    required String title,
    required Widget child,
  }) {
    return Container(
      height: 66,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.90),
            Colors.white.withOpacity(0.82),
            const Color(0xFFE8F5E9).withOpacity(0.72),
          ],
        ),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.92)),
          bottom: BorderSide(color: Colors.white.withOpacity(0.88)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_crystalCyan, _accent, _crystalViolet],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(99),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.30),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 17,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: _ink,
                letterSpacing: -0.35,
              ),
            ),
          ),
          const SizedBox(width: 10),
          child,
        ],
      ),
    );
  }

  Widget _sectionAction({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.94),
            Colors.white.withOpacity(0.84),
            _crystalCyan.withOpacity(0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withOpacity(0.70)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: _accent,
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          minimumSize: const Size(0, 38),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionToolbar() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.94),
            Colors.white.withOpacity(0.82),
            _crystalViolet.withOpacity(0.10),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.70)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: "Close selection",
            icon: const Icon(Icons.close_rounded, color: _ink),
            onPressed: controller.clearSelection,
          ),
          Expanded(
            child: Text(
              "${controller.selectedProductIds.length} selected",
              style: const TextStyle(color: _ink, fontWeight: FontWeight.w800),
            ),
          ),
          _selectionAction(
            icon: Icons.copy_all_outlined,
            tooltip: "Copy",
            onPressed: controller.copySelected,
          ),
          _selectionAction(
            icon: Icons.star_outline_rounded,
            tooltip: "Toggle special",
            onPressed: controller.toggleSpecialForSelected,
          ),
          _selectionAction(
            icon: Icons.delete_outline_rounded,
            tooltip: "Delete",
            color: const Color(0xFFDC2626),
            onPressed: controller.deleteSelected,
          ),
        ],
      ),
    );
  }

  Widget _selectionAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    Color color = _ink,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.50),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withOpacity(0.82)),
      ),
      child: IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, color: color, size: 20),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Size size, ShopModel shop) {
    return Obx(() {
      return SliverAppBar(
        expandedHeight: controller.isSearchOpen.value ? 68 : 390,
        toolbarHeight: 64,
        floating: false,
        pinned: true,
        snap: false,
        backgroundColor: AppColors.success.withOpacity(0.50),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(0.08),
        leading:
        controller.isSearchOpen.value
            ? null
            : LayoutBuilder(
          builder: (context, constraints) {
            final settings =
            context
                .dependOnInheritedWidgetOfExactType<
                FlexibleSpaceBarSettings
            >();
            // If somehow settings are not available, default to showing leading (safe)
            final bool isCollapsed =
            settings == null
                ? true
                : settings.currentExtent <= settings.minExtent + 10;

            return AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 200),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: isCollapsed
                    ? buildCircularAvatarWithCyanBorder(
                  imageUrl: shop.shopLogo ?? '',
                  radius: 20,
                )
                    : Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.70),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Image.asset("assets/img/logo.png"),
                ),
              ),
            );
          },
        ),
        titleSpacing: 0,

        title:
        controller.isSearchOpen.value
            ? Padding(
          padding: const EdgeInsets.only(left: 10, right: 4),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: controller.searchController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: "Search your products",
                prefixIcon: Icon(Icons.search_rounded, size: 21),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 13),
                hintStyle: TextStyle(color: _muted, fontSize: 14),
              ),
              style: const TextStyle(color: _ink, fontSize: 14),
            ),
          ),
        )
            : LayoutBuilder(
          builder: (context, constraints) {
            final settings =
            context
                .dependOnInheritedWidgetOfExactType<
                FlexibleSpaceBarSettings
            >();
            final bool isCollapsed =
            settings == null
                ? true
                : settings.currentExtent <= settings.minExtent + 10;

            return AnimatedOpacity(
              opacity: isCollapsed ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: SafeArea(
                child: Container(
                  color: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 5,
                  ), // match leading/actions spacing
                  child: ListTile(
                    minTileHeight: 0,
                    leading: null,
                    horizontalTitleGap: 0,
                    minLeadingWidth: 0,
                    title: Text(
                      shop.shopName ?? "My Shop",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0,
                      ),
                    ),
                    subtitle: Text(
                      shop.subCategory!,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            );
          },
        ),

        actions:
        controller.isSearchOpen.value
            ? [
          _appBarAction(
            icon: Icons.close_rounded,
            tooltip: "Close search",
            onPressed: () {
              controller.isSearchOpen.value = false;
              controller.searchController.clear();
            },
          ),
        ]
            : [
          TextButton.icon(
            icon: const Icon(Icons.storefront_rounded, size: 18),
            label: const Text(
              "Customer mode",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11),
            ),
            style: TextButton.styleFrom(
              foregroundColor: _accent,
              backgroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withOpacity(0.70)),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              minimumSize: const Size(0, 38),
            ),
            onPressed:
                () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
          ),
          _appBarAction(
            tooltip: "Product Enquiries",
            icon: Icons.chat_bubble_outline_rounded,
            onPressed: () {
              Get.toNamed(AppRoutes.productEnquiriesScreen);
            },
          ),
          _appBarAction(
            tooltip: "Search products",
            icon: Icons.search_rounded,
            onPressed: () {
              controller.isSearchOpen.value = true;
            },
          ),
          _appBarAction(
            tooltip: "More options",
            icon: Icons.more_vert_rounded,
            onPressed: () {
              _showMenuPopup(context);
            },
          ),
        ],

        flexibleSpace:
        controller.isSearchOpen.value
            ? null
            : FlexibleSpaceBar(
          background: SafeArea(
            child: _buildShopHeader(shop, size, context),
          ),
        ),
      );
    });
  }

  Widget _appBarAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 40,
      height: 40,
      margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: _accent, size: 21),
        onPressed: onPressed,
      ),
    );
  }

  Widget buildCircularAvatarWithCyanBorder({
    required String imageUrl,
    double radius = 30,
    double borderWidth = 2,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [_crystalCyan, _crystalViolet],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: CircleAvatar(
          radius: radius - borderWidth,
          backgroundImage: imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
          backgroundColor: const Color(0xFFE2E8F0),
          child: imageUrl.isEmpty
              ? Icon(
            Icons.storefront_rounded,
            size: radius,
            color: _muted,
          )
              : null,
        ),
      ),
    );
  }

  Widget _buildShopHeader(ShopModel shop, Size size, BuildContext context) {
    return GestureDetector(
      onTap: () {
        ShopDetailsBottomSheet.show(context, shop);
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          72,
          16,
          12,
        ),
        child: Card(
          elevation: 0,
          color: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            decoration: _crystalDecoration(
              radius: 24,
              tint: _crystalViolet,
              borderWidth: 1.5,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: Colors.white.withOpacity(0.76),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: ListTile(
                    leading: buildCircularAvatarWithCyanBorder(
                      imageUrl: shop.shopLogo ?? '',
                      radius: 27,
                    ),
                    title: Text(
                      shop.shopName ?? "My Shop",
                      maxLines: 1,
                      style: const TextStyle(
                        overflow: TextOverflow.ellipsis,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        letterSpacing: -0.5,
                      ),
                    ),
                    subtitle: Text(
                      shop.subCategory ?? "Your shop",
                      style: TextStyle(
                        fontSize: 12,
                        color: _muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                    trailing: Transform.scale(
                      scale: 0.85,
                      child: Switch(
                        trackOutlineColor:
                        const WidgetStatePropertyAll(Colors.transparent),
                        value: controller.isShopOpen.value,
                        activeColor: AppColors.white,
                        activeTrackColor: AppColors.success,
                        inactiveTrackColor: const Color(0xFFE2E8F0),
                        inactiveThumbColor: const Color(0xFF94A3B8),
                        onChanged: controller.toggleShopOpen,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Background Image with Opacity
                      ClipRRect(
                        borderRadius: const BorderRadiusDirectional.only(
                          bottomEnd: Radius.circular(24),
                          bottomStart: Radius.circular(24),
                        ),
                        child:
                        shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                            ? CachedNetworkImage(
                          imageUrl:
                          shop.shopLogo ??
                              "https://images.pexels.com/photos/135620/pexels-photo-135620.jpeg?cs=srgb&dl=pexels-shattha-pilabut-38930-135620.jpg&fm=jpg",
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          placeholder:
                              (_, __) => Container(
                            color: Colors.grey.shade50,
                            child: Center(
                              child: Image.asset(
                                "assets/img/logo.png",

                                fit: BoxFit.contain,
                                opacity: AlwaysStoppedAnimation(
                                  0.1,
                                ),
                              ),
                            ),
                          ),
                          errorWidget:
                              (_, __, ___) => Container(
                            color: Colors.grey.shade50,
                            child: Center(
                              child: Image.asset(
                                "assets/img/logo.png",

                                fit: BoxFit.contain,

                                opacity: AlwaysStoppedAnimation(
                                  0.1,
                                ),
                              ),
                            ),
                          ),
                        )
                            : Container(
                          color: Colors.grey.shade50,
                          child: Center(
                            child: Image.asset(
                              "assets/img/logo.png",
                              width: 60,
                              height: 60,
                              opacity: AlwaysStoppedAnimation(0.2),
                            ),
                          ),
                        ),
                      ),

                      // Content Overlay
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(24),
                          ),
                          // gradient: LinearGradient(
                          //   begin: Alignment.topCenter,
                          //   end: Alignment.bottomCenter,
                          //   colors: [
                          //     Colors.transparent,
                          //     Colors.black.withOpacity(0.7),
                          //   ],
                          //   stops: const [0.5, 1.0],
                          // ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.7), // Dark at top
                              Colors.transparent, // Fade to clear
                              Colors.transparent, // Clear in middle
                              Colors.black.withOpacity(
                                0.7,
                              ), // Dark at bottom again
                            ],
                            stops: const [0.0, 0.34, 0.62, 1.0],
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Spacer(),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,

                              children: [
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.start,

                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      // Shop Status Toggle
                                      _modernInfoRow(
                                        "Phone",
                                        Icons.phone,
                                        shop.shopPhone ?? "Not added",
                                        Colors.white,
                                      ),
                                      SizedBox(height: 2),

                                      _modernInfoRow(
                                        "Email",
                                        Icons.email_outlined,
                                        shop.email ?? "Not added",
                                        Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,

                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.end,

                                        children: [
                                          Icon(
                                            controller.isShopOpen.value
                                                ? Icons.store_outlined
                                                : Icons
                                                .store_mall_directory_outlined,
                                            size: 18,
                                            color:
                                            controller.isShopOpen.value
                                                ? Colors.white
                                                : Colors.white,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            controller.isShopOpen.value
                                                ? "Shop is Open"
                                                : "Shop is Closed",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color:
                                              controller.isShopOpen.value
                                                  ? Colors.white
                                                  : Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 2),
                                      if (controller
                                          .nextOpenTime
                                          .value
                                          .isNotEmpty)
                                        Text(
                                          controller.nextOpenTime.value,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 5,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                            shop.shopVerified == true
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFF59E0B),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                shop.shopVerified == true
                                    ? Icons.verified
                                    : Icons.info_outline,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                shop.shopVerified == true
                                    ? "Verified"
                                    : "Unverified",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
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

  // Modern Info Row
  Widget _modernInfoRow(
      String label,
      IconData icon,
      String value,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF10234E).withOpacity(0.58),
            _accent.withOpacity(0.26),
            _crystalViolet.withOpacity(0.22),
          ],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white.withOpacity(0.38)),
        boxShadow: [
          BoxShadow(
            color: _crystalCyan.withOpacity(0.12),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 9,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            height: 164,
            decoration: _crystalDecoration(
              radius: 20,
              tint: _crystalCyan,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withOpacity(0.90),
                          _crystalCyan.withOpacity(0.42),
                          _crystalViolet.withOpacity(0.22),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white),
                      boxShadow: [
                        BoxShadow(
                          color: _accent.withOpacity(0.16),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      size: 24,
                      color: _accent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Create your first banner",
                    style: TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Promote an offer or a newly arrived product",
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(left: 16),
        child: SizedBox(
          height: 174,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.82,
                margin: const EdgeInsets.only(right: 14, bottom: 8),
                decoration: _crystalDecoration(
                  radius: 20,
                  tint: _crystalViolet,
                  borderWidth: 2,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                            'banners': FieldValue.arrayRemove([imageUrl]),
                          });

                          // 3. Update local state
                          controller.banners.removeWhere(
                                (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/img/logo.png", // Your app logo

                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.6),
                          ),
                        ),
                      ),
                      errorWidget:
                          (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.grey.shade600,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Failed to load",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts =
      controller.recentProducts
          .where((p) => (p.isSpecialItem == true) && (p.isDeleted != true))
          .toList();

      if (specialProducts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildEmptyState(
            icon: Icons.star_outline_rounded,
            title: "No special products yet",
            subtitle: "Long-press a product and mark it as special.",
            height: 158,
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: SizedBox(
          height: 400, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Filter out deleted products
      final activeProducts =
      controller.recentProducts.where((p) => p.isDeleted != true).toList();

      if (activeProducts.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _buildEmptyState(
            icon: Icons.inventory_2_outlined,
            title: "Your catalogue is empty",
            subtitle: "Add your first product to start building your shop.",
            height: 210,
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40, top: 2),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: size.width >= 900
                ? 4
                : size.width >= 600
                ? 3
                : 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: size.width >= 600 ? 0.72 : 0.68,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId = product.productId ?? '';

    return Obx(() {
      final bool isSelected = controller.selectedProductIds.contains(productId);
      final bool inStock = product.generalAttributes?['inStock'] == true;
      final String price =
          product.generalAttributes?['sellingPrice']?.toString() ?? '0';

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (details) {
          HapticFeedback.mediumImpact();
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(
              context,
              product,
              productId,
              details.globalPosition,
            );
          } else {
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: _crystalDecoration(
            radius: 18,
            tint: isSelected ? _crystalViolet : _crystalCyan,
            borderColor:
            isSelected ? _accent : Colors.white.withOpacity(0.94),
            borderWidth: isSelected ? 2 : 1.2,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 62,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withOpacity(0.88),
                            const Color(0xFFEAF6FF).withOpacity(0.72),
                            _crystalViolet.withOpacity(0.10),
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Color(0xFFCBD5E1),
                              size: 34,
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFFCBD5E1),
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _productBadge(
                        label: inStock ? 'In stock' : 'Out of stock',
                        foreground: inStock
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB91C1C),
                        background: inStock
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEE2E2),
                      ),
                    ),
                    if (product.isSpecialItem == true)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFB020), Color(0xFFF97316)],
                            ),
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF59E0B).withOpacity(0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    if (isSelected)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _crystalCyan.withOpacity(0.10),
                                _accent.withOpacity(0.14),
                                _crystalViolet.withOpacity(0.14),
                              ],
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              margin: const EdgeInsets.all(8),
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                color: _accent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 38,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.productName ?? 'Unnamed product',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '₹$price',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _accent,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withOpacity(0.88),
                                  _crystalCyan.withOpacity(0.38),
                                  _crystalViolet.withOpacity(0.18),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: Colors.white),
                              boxShadow: [
                                BoxShadow(
                                  color: _accent.withOpacity(0.13),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_outward_rounded,
                              size: 15,
                              color: _accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _productBadge({
    required String label,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withOpacity(0.86), background],
        ),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withOpacity(0.92)),
        boxShadow: [
          BoxShadow(
            color: foreground.withOpacity(0.10),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 8,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    double? height,
  }) {
    final content = Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: _crystalDecoration(
        radius: 20,
        tint: _crystalViolet,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: height == null ? MainAxisSize.min : MainAxisSize.max,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.92),
                  _crystalCyan.withOpacity(0.42),
                  _crystalViolet.withOpacity(0.25),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(icon, color: _accent, size: 25),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );

    if (height != null) return content;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: content,
      ),
    );
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            flexibleSpace: Container(
              decoration: _crystalDecoration(
                radius: 24,
                tint: _crystalViolet,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: _crystalDecoration(
                      radius: 20,
                      tint: _crystalCyan,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: _crystalDecoration(
                      radius: 20,
                      tint: _crystalViolet,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: _crystalDecoration(
                      radius: 20,
                      tint: _crystalCyan,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      color: Colors.white,
      shadowColor: Colors.black.withOpacity(0.18),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.wallet),
            title: const Text("Plans & Recharges"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(
                    () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
              );
            },
          ),
        ),

        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
      BuildContext context,
      dynamic product,
      String productId,
      Offset tapPosition, // The position where user long-pressed
      ) {
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,
      color: Colors.white,
      shadowColor: Colors.black.withOpacity(0.18),

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                        "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
              currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
              currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                        "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                          currentSpecial
                              ? Colors.orange.shade700
                              : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                      (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                        "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                      (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),

        ///  Category implementation
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products =
      controller.recentProducts
          .where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      )
          .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  List<Widget> _buildCategorySlivers(Size size) {
    const productCategories = <String>[
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
      final products = controller.recentProducts.where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      );
      return products.isNotEmpty;
    })
        .map((category) {
      return SliverStickyHeader(
        header: _buildStickySectionHeader(
          title: _categoryTitle(category),
          child: _sectionAction(
            label: "Add product",
            icon: Icons.add_rounded,
            onPressed: controller.openAddProduct,
          ),
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCategoryProductsSection(size, category),
              SizedBox(height: size.height * 0.02),
            ],
          ),
        ),
      );
    })
        .toList();
  }

  String _categoryTitle(String category) {
    const labels = <String, String>{
      "newInArea": "Newly Known",
      "premium": "Premium",
      "recommended": "Recommended",
      "trending": "Trending",
    };
    return labels[category] ?? category.capitalizeFirst ?? category;
  }
}*/
/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import 'shop_dashboard_controller.dart';

class _PinnedToolbarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedToolbarDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 54;

  @override
  double get maxExtent => 54;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _PinnedToolbarDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}

class _ProductGroup {
  const _ProductGroup({required this.title, required this.products});

  final String title;
  final List<ProductModel> products;
}

class ShopDashboardScreen extends StatelessWidget {
  ShopDashboardScreen({super.key});

  static const Color _navy = Color(0xFF08162F);
  static const Color _ink = Color(0xFF0F1D3A);
  static const Color _muted = Color(0xFF64748B);
  static const Color _purple = Color(0xFF5D45F5);
  static const Color _cyan = Color(0xFF38C7F3);
  static const Color _green = Color(0xFF27D65B);
  static const Color _page = Color(0xFFF8FAFF);

  final ShopDashboardController controller =
  Get.find<ShopDashboardController>();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _page,
        body: Obx(() {
          if (controller.isLoading.value) {
            return _buildLoading();
          }

          final shop = controller.shop.value;
          if (shop == null) {
            return _emptyPage(
              icon: Icons.storefront_outlined,
              title: 'Shop not found',
              subtitle: 'Pull down to try loading your shop again.',
            );
          }

          final groups = _groupProducts(shop);

          return RefreshIndicator(
            color: _purple,
            onRefresh: controller.refreshData,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                _buildPhotoHero(context, size, shop),
                if (controller.isSelectionMode.value)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _PinnedToolbarDelegate(
                      child: _selectionToolbar(),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: _sectionHeader(
                    title: 'Banners',
                    actionLabel: '+ Add',
                    onAction: () => _openAddBanner(context),
                  ),
                ),
                SliverToBoxAdapter(child: _bannerCarousel(context, size)),
                if (groups.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      child: _emptyPanel(
                        icon: Icons.inventory_2_outlined,
                        title: 'No products yet',
                        subtitle:
                        'Add your first product to start a category section.',
                        actionLabel: '+ Add Product',
                        onAction: controller.openAddProduct,
                      ),
                    ),
                  )
                else
                  ..._categorySlivers(context, size, groups),
                const SliverToBoxAdapter(child: SizedBox(height: 48)),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Photo-first hero
  // ---------------------------------------------------------------------------

  Widget _buildPhotoHero(
      BuildContext context,
      Size size,
      ShopModel shop,
      ) {
    final topPadding = MediaQuery.paddingOf(context).top;
    const toolbarHeight = 78.0;
    final expandedHeight = (size.height * 0.60).clamp(500.0, 620.0).toDouble();

    return SliverAppBar(
      pinned: true,
      floating: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      leadingWidth: 66,
      backgroundColor: _navy,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
        child: _darkGlassButton(
          tooltip: 'Home',
          icon: Icons.home_rounded,
          onTap: () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
        ),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          _profileAvatar(shop.shopLogo ?? ''),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              shop.shopName ?? 'My Shop',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
              ),
            ),
          ),
        ],
      ),
      actions: [
        _enquiryButton(),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 10, 10),
          child: _darkGlassButton(
            tooltip: 'More options',
            icon: Icons.more_vert_rounded,
            onTap: () => _showMainMenu(context),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: _shopPhoto(shop),
            ),
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Color(0x8A020817),
                    ],
                    stops: [0.0, 0.56, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              top: topPadding + toolbarHeight + 18,
              right: 12,
              child: _rightHeroControls(context, shop),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopPhoto(ShopModel shop) {
    final imageUrl = shop.shopLogo ?? '';

    if (imageUrl.isEmpty) {
      return Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: Image.asset(
          'assets/img/logo.png',
          width: 86,
          opacity: const AlwaysStoppedAnimation(0.30),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _cyan),
      ),
      errorWidget: (_, __, ___) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const Icon(
          Icons.storefront_rounded,
          color: Colors.white54,
          size: 64,
        ),
      ),
    );
  }

  Widget _profileAvatar(String imageUrl) {
    return Container(
      width: 46,
      height: 46,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [_cyan, Colors.white, _purple]),
      ),
      child: CircleAvatar(
        backgroundColor: const Color(0xFF233454),
        backgroundImage: imageUrl.isEmpty ? null : NetworkImage(imageUrl),
        child: imageUrl.isEmpty
            ? const Icon(Icons.person_rounded, color: Colors.white)
            : null,
      ),
    );
  }

  Widget _darkGlassButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: _darkGlass(radius: 16),
            child: Center(
              child: Icon(icon, color: Colors.white, size: 26),
            ),
          ),
        ),
      ),
    );
  }

  Widget _enquiryButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.toNamed(AppRoutes.productEnquiriesScreen),
          child: Ink(
            width: 58,
            decoration: _darkGlass(radius: 16),
            child: Stack(
              children: [
                const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Enquiries',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 7,
                  top: 7,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF4A55),
                      shape: BoxShape.circle,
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

  Widget _rightHeroControls(BuildContext context, ShopModel shop) {
    return Container(
      width: 94,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: _darkGlass(radius: 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.isShopOpen.value ? 'OPEN' : 'CLOSED',
                  style: TextStyle(
                    color: controller.isShopOpen.value
                        ? const Color(0xFF64F59A)
                        : const Color(0xFFFF8B91),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Transform.scale(
                  scale: 0.78,
                  child: Switch(
                    value: controller.isShopOpen.value,
                    onChanged: controller.toggleShopOpen,
                    activeColor: Colors.white,
                    activeTrackColor: _green,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFFEF5350),
                    trackOutlineColor:
                    const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _heroAction(
            icon: Icons.campaign_rounded,
            label: 'Announcement',
            onTap: () => ShopFollowerNotificationSheet.show(context),
          ),
          const SizedBox(height: 20),
          _heroAction(
            icon: Icons.photo_library_outlined,
            label: 'Insight',
            onTap: () => Get.to(ViewShopProfileScreen()),
          ),
        ],
      ),
    );
  }

  Widget _heroAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ink(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.28),
                    _purple.withOpacity(0.58),
                    _cyan.withOpacity(0.24),
                  ],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.72)),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withOpacity(0.34),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 27),
            ),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _darkGlass({required double radius}) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF18305C).withOpacity(0.92),
          const Color(0xFF111E42).withOpacity(0.88),
          _purple.withOpacity(0.40),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.28)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.26),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Banners
  // ---------------------------------------------------------------------------

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      color: _page,
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 21,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.45,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: _purple,
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  void _openAddBanner(BuildContext context) {
    AddBannerBottomSheet.show(
      context: context,
      onSave: (_) async => controller.refreshData(),
    );
  }

  Widget _bannerCarousel(BuildContext context, Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _emptyPanel(
            icon: Icons.add_photo_alternate_outlined,
            title: 'Create your first banner',
            subtitle: 'Promote offers and new arrivals to your customers.',
            actionLabel: '+ Add Banner',
            onAction: () => _openAddBanner(context),
          ),
        );
      }

      return SizedBox(
        height: 206,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
          physics: const BouncingScrollPhysics(),
          scrollDirection: Axis.horizontal,
          itemCount: controller.banners.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            final imageUrl =
                controller.banners[index]['imageUrl']?.toString() ?? '';
            return _bannerCard(context, imageUrl, size.width * 0.82);
          },
        ),
      );
    });
  }

  Widget _bannerCard(BuildContext context, String imageUrl, double width) {
    return Container(
      width: width,
      decoration: _lightCrystal(radius: 20),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => const ColoredBox(
              color: Color(0xFFE8EDFF),
              child: Center(child: CircularProgressIndicator(color: _purple)),
            ),
            errorWidget: (_, __, ___) => const ColoredBox(
              color: Color(0xFFE8EDFF),
              child: Icon(
                Icons.broken_image_outlined,
                color: _muted,
                size: 42,
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xA6000819)],
                stops: [0.52, 1.0],
              ),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 11,
            child: _pill(
              label: 'Active',
              foreground: const Color(0xFF087A36),
              background: const Color(0xFFDDFCE8),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              child: IconButton(
                tooltip: 'Manage banner',
                icon: const Icon(Icons.edit_rounded, color: _ink, size: 19),
                onPressed: () => _showBannerActions(context, imageUrl),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBannerActions(BuildContext context, String imageUrl) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: _purple,
                  ),
                  title: const Text('Add another banner'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openAddBanner(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Delete banner',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _deleteBanner(imageUrl);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteBanner(String imageUrl) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete banner?'),
        content: const Text('This banner will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await StorageService.deleteShopBanner(imageUrl);
      await FirebaseFirestore.instance
          .collection('shops')
          .doc(ShopGlobal.instance.shopId)
          .update({
        'banners': FieldValue.arrayRemove([imageUrl]),
      });
      controller.banners.removeWhere((item) => item['imageUrl'] == imageUrl);
      ShopGlobal.instance.removeBanner(imageUrl);
      Get.snackbar('Deleted', 'Banner removed successfully');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to delete banner',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Product categories
  // ---------------------------------------------------------------------------

  List<_ProductGroup> _groupProducts(ShopModel shop) {
    final products = controller.recentProducts
        .where((product) => product.isDeleted != true)
        .toList();

    if (products.isEmpty) return const [];

    final configuredCategories = <String>[];
    final shopCategories = shop.shopCategories;
    if (shopCategories != null) {
      for (final category in shopCategories) {
        final value = category.toString().trim();
        if (value.isNotEmpty && !configuredCategories.contains(value)) {
          configuredCategories.add(value);
        }
      }
    }

    final groups = <_ProductGroup>[];
    final assignedIds = <String>{};

    for (final category in configuredCategories) {
      final matches = products.where((product) {
        final productCategories = product.categories;
        if (productCategories == null) return false;
        return productCategories.any(
              (value) => value.toString().trim().toLowerCase() ==
              category.toLowerCase(),
        );
      }).toList();

      if (matches.isNotEmpty) {
        groups.add(
          _ProductGroup(
            title: _categoryLabel(category),
            products: matches,
          ),
        );
        assignedIds.addAll(matches.map((product) => product.productId ?? ''));
      }
    }

    // If the shop category list and product category values are not identical,
    // use every category found on the products so that no category disappears.
    if (groups.isEmpty) {
      final discovered = <String, List<ProductModel>>{};
      for (final product in products) {
        final productCategories = product.categories;
        if (productCategories == null || productCategories.isEmpty) continue;
        for (final rawCategory in productCategories) {
          final category = rawCategory.toString().trim();
          if (category.isEmpty) continue;
          discovered.putIfAbsent(category, () => <ProductModel>[]).add(product);
        }
      }
      for (final entry in discovered.entries) {
        groups.add(
          _ProductGroup(
            title: _categoryLabel(entry.key),
            products: entry.value,
          ),
        );
        assignedIds.addAll(
          entry.value.map((product) => product.productId ?? ''),
        );
      }
    }

    final uncategorized = products.where((product) {
      final id = product.productId ?? '';
      return !assignedIds.contains(id);
    }).toList();

    if (uncategorized.isNotEmpty) {
      groups.add(
        _ProductGroup(title: 'Other Products', products: uncategorized),
      );
    }

    return groups.isEmpty
        ? [_ProductGroup(title: 'Other Products', products: products)]
        : groups;
  }

  String _categoryLabel(String value) {
    const labels = <String, String>{
      'newInArea': 'Newly Known',
      'premium': 'Premium',
      'recommended': 'Recommended',
      'trending': 'Trending',
    };
    if (labels.containsKey(value)) return labels[value]!;

    final spaced = value
        .replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .replaceAll('_', ' ')
        .trim();
    if (spaced.isEmpty) return value;
    return '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }

  List<Widget> _categorySlivers(
      BuildContext context,
      Size size,
      List<_ProductGroup> groups,
      ) {
    final slivers = <Widget>[];

    for (final group in groups) {
      slivers.add(
        SliverToBoxAdapter(
          child: _sectionHeader(
            title: group.title,
            actionLabel: 'View all',
            onAction: () => _showAllCategoryProducts(context, group),
          ),
        ),
      );
      slivers.add(
        SliverToBoxAdapter(
          child: _productRow(context, size, group.products),
        ),
      );
    }

    return slivers;
  }

  Widget _productRow(
      BuildContext context,
      Size size,
      List<ProductModel> products,
      ) {
    final cardWidth = (size.width * 0.68).clamp(238.0, 310.0).toDouble();

    return SizedBox(
      height: 174,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
        physics: const BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return _productCard(context, products[index], cardWidth);
        },
      ),
    );
  }

  Widget _productCard(
      BuildContext context,
      ProductModel product,
      double width,
      ) {
    final productId = product.productId ?? '';
    final inStock = product.generalAttributes?['inStock'] == true;
    final price = product.generalAttributes?['sellingPrice']?.toString() ?? '0';

    return Obx(() {
      final selected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showProductActions(context, product);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: width,
          decoration: _lightCrystal(
            radius: 18,
            selected: selected,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: width * 0.45,
                    height: double.infinity,
                    child: ColoredBox(
                      color: const Color(0xFFF0F2F8),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Color(0xFFB8C0D4),
                              size: 34,
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFFB8C0D4),
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 14, 8, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 26),
                            child: Text(
                              product.productName ?? 'Unnamed product',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 13,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '₹$price',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 7),
                          _pill(
                            label: inStock ? 'In stock' : 'Out of stock',
                            foreground: inStock
                                ? const Color(0xFF087A36)
                                : const Color(0xFFB42318),
                            background: inStock
                                ? const Color(0xFFDDFCE8)
                                : const Color(0xFFFFE3E1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 3,
                right: 3,
                child: IconButton(
                  tooltip: 'Manage product',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.more_vert_rounded, size: 19),
                  onPressed: () => _showProductActions(context, product),
                ),
              ),
              if (selected)
                const Positioned(
                  left: 8,
                  top: 8,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: _purple,
                    child: Icon(Icons.check_rounded, color: Colors.white, size: 16),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _showAllCategoryProducts(
      BuildContext context,
      _ProductGroup group,
      ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 6, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.title,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: group.products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return SizedBox(
                        height: 146,
                        child: _productCard(
                          context,
                          group.products[index],
                          double.infinity,
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Product management
  // ---------------------------------------------------------------------------

  void _showProductActions(BuildContext context, ProductModel product) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final isSpecial = product.isSpecialItem == true;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: const Text('Open product'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Get.to(() => ProductDetailsScreen(product: product));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_all_outlined),
                  title: const Text('Copy product'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _copyProduct(product);
                  },
                ),
                ListTile(
                  leading: Icon(
                    isSpecial ? Icons.star_rounded : Icons.star_border_rounded,
                    color: const Color(0xFFF59E0B),
                  ),
                  title: Text(
                    isSpecial ? 'Remove from Special' : 'Mark as Special',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _toggleSpecial(product);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: const Text('Add to discovery section'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showDiscoverySections(context, product);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.check_circle_outline_rounded),
                  title: const Text('Select multiple'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    controller.isSelectionMode.value = true;
                    controller.toggleSelection(product.productId ?? '');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Delete product',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _deleteProduct(product);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _copyProduct(ProductModel product) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Copy product?'),
        content: Text(
          'Create a duplicate of "${product.productName ?? 'this product'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Copy'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final copied = await controller.firestoreService.copyProduct(product);
      controller.recentProducts.insert(0, copied);
      Get.snackbar('Success', 'Product duplicated');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to copy product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _toggleSpecial(ProductModel product) async {
    final productId = product.productId ?? '';
    if (productId.isEmpty) return;

    final current = product.isSpecialItem == true;
    try {
      await controller.firestoreService.toggleProductSpecial(
        productId,
        current,
      );
      final index = controller.recentProducts.indexWhere(
            (item) => item.productId == productId,
      );
      if (index != -1) {
        controller.recentProducts[index] = controller.recentProducts[index]
            .copyWith(isSpecialItem: !current);
        controller.recentProducts.refresh();
      }
      Get.snackbar(
        'Updated',
        current ? 'Removed from Special' : 'Marked as Special',
      );
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to update product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final productId = product.productId ?? '';
    if (productId.isEmpty) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          'Permanently delete "${product.productName ?? 'this product'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await controller.firestoreService.softDeleteProduct(productId);
      controller.recentProducts.removeWhere(
            (item) => item.productId == productId,
      );
      Get.snackbar('Deleted', 'Product removed');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to delete product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  void _showDiscoverySections(BuildContext context, ProductModel product) {
    final categoryController = Get.isRegistered<ShopProductController>()
        ? Get.find<ShopProductController>()
        : Get.put(ShopProductController());
    final shop = controller.shop.value;
    if (shop == null) return;

    const sections = <Map<String, String>>[
      {'key': 'newInArea', 'label': 'Newly Known'},
      {'key': 'premium', 'label': 'Premium'},
      {'key': 'recommended', 'label': 'Recommended'},
      {'key': 'trending', 'label': 'Trending'},
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Add to discovery section',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                ...sections.map((section) {
                  final key = section['key']!;
                  final used = shop.categoryUsage[key] ?? 0;
                  final limit = shop.categoryLimits[key] ?? 0;
                  final disabled = limit > 0 && used >= limit;

                  return ListTile(
                    enabled: !disabled && !categoryController.isAssigning.value,
                    title: Text(section['label']!),
                    subtitle: Text(
                      limit > 0 ? '$used of $limit used' : '$used used',
                    ),
                    trailing: categoryController.isAssigning.value
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : Icon(
                      disabled
                          ? Icons.lock_outline_rounded
                          : Icons.add_rounded,
                    ),
                    onTap: disabled
                        ? null
                        : () async {
                      final shopId = UserGlobal.instance.shopId;
                      final productId = product.productId;
                      if (shopId == null || productId == null) return;
                      await categoryController.assignCategory(
                        shopId: shopId,
                        productId: productId,
                        categoryName: key,
                      );
                      if (sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                      }
                      await controller.refreshData();
                    },
                  );
                }),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _selectionToolbar() {
    return Container(
      color: const Color(0xFFF0F3FF),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: controller.clearSelection,
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: Text(
              '${controller.selectedProductIds.length} selected',
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            onPressed: controller.copySelected,
            icon: const Icon(Icons.copy_all_outlined),
          ),
          IconButton(
            tooltip: 'Toggle Special',
            onPressed: controller.toggleSpecialForSelected,
            icon: const Icon(Icons.star_outline_rounded),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: controller.deleteSelected,
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Main menu and shared visuals
  // ---------------------------------------------------------------------------

  void _showMainMenu(BuildContext context) {
    showMenu<void>(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 76, 8, 0),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      items: [
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text('Shop Profile'),
            onTap: () {
              Navigator.pop(context);
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: const Text('User Profile'),
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.wallet_outlined),
            title: const Text('Plans & Recharges'),
            onTap: () {
              Navigator.pop(context);
              Get.to(
                    () => PackageSelectionPage(
                  shopId: UserGlobal.instance.shopId!,
                ),
              );
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () {
              Navigator.pop(context);
              controller.logout(context);
            },
          ),
        ),
      ],
    );
  }

  BoxDecoration _lightCrystal({
    required double radius,
    bool selected = false,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          const Color(0xFFFAFBFF),
          _cyan.withOpacity(0.08),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: selected ? _purple : Colors.white,
        width: selected ? 2 : 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF23345F).withOpacity(0.14),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ],
    );
  }

  Widget _pill({
    required String label,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _emptyPanel({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _lightCrystal(radius: 20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: const Color(0xFFE9EDFF),
            child: Icon(icon, color: _purple),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(backgroundColor: _purple),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _emptyPage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _emptyPanel(
          icon: icon,
          title: title,
          subtitle: subtitle,
          actionLabel: 'Try again',
          onAction: controller.refreshData,
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE3E8F2),
      highlightColor: Colors.white,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(height: 560, color: Colors.white),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
*/
/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import 'shop_dashboard_controller.dart';

class _PinnedToolbarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedToolbarDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 54;

  @override
  double get maxExtent => 54;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _PinnedToolbarDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}

class _ProductGroup {
  const _ProductGroup({required this.title, required this.products});

  final String title;
  final List<ProductModel> products;
}

class ShopDashboardScreen extends StatelessWidget {
  ShopDashboardScreen({super.key});

  static const Color _navy = Color(0xFF08162F);
  static const Color _ink = Color(0xFF0F1D3A);
  static const Color _muted = Color(0xFF64748B);
  static const Color _purple = Color(0xFF5D45F5);
  static const Color _cyan = Color(0xFF38C7F3);
  static const Color _green = Color(0xFF27D65B);
  static const Color _page = Color(0xFFF8FAFF);

  final ShopDashboardController controller =
  Get.find<ShopDashboardController>();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.success.withOpacity(0.5),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Container(
        decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Obx(() {
            if (controller.isLoading.value) {
              return _buildLoading();
            }

            final shop = controller.shop.value;
            if (shop == null) {
              return _emptyPage(
                icon: Icons.storefront_outlined,
                title: 'Shop not found',
                subtitle: 'Pull down to try loading your shop again.',
              );
            }

            final groups = _groupProducts(shop);

            return RefreshIndicator(
              color: _purple,
              onRefresh: controller.refreshData,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  _buildPhotoHero(context, size, shop),
                  if (controller.isSelectionMode.value)
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _PinnedToolbarDelegate(
                        child: _selectionToolbar(),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: _sectionHeader(
                      title: 'Banners',
                      actionLabel: '+ Add',
                      onAction: () => _openAddBanner(context),
                    ),
                  ),
                  SliverToBoxAdapter(child: _bannerCarousel(context, size)),
                  if (groups.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        child: _emptyPanel(
                          icon: Icons.inventory_2_outlined,
                          title: 'No products yet',
                          subtitle:
                          'Add your first product to start a category section.',
                          actionLabel: '+ Add Product',
                          onAction: controller.openAddProduct,
                        ),
                      ),
                    )
                  else
                    ..._categorySlivers(context, size, groups),
                  const SliverToBoxAdapter(child: SizedBox(height: 48)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Photo-first hero
  // ---------------------------------------------------------------------------

  Widget _buildPhotoHero(
      BuildContext context,
      Size size,
      ShopModel shop,
      ) {
    final topPadding = MediaQuery.paddingOf(context).top;
    const toolbarHeight = kToolbarHeight;
    final expandedHeight = (size.height * 0.48).clamp(390.0, 480.0).toDouble();

    return SliverAppBar(
      pinned: true,
      floating: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      leadingWidth: 58,
      backgroundColor: AppColors.success.withOpacity(0.5),
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.success.withOpacity(0.5),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: _darkGlassButton(
          tooltip: 'Home',
          icon: Icons.home_rounded,
          onTap: () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
        ),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          _profileAvatar(shop.shopLogo ?? ''),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              shop.shopName ?? 'My Shop',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
              ),
            ),
          ),
        ],
      ),
      actions: [
        _enquiryButton(),
        Padding(
          padding: const EdgeInsets.fromLTRB(3, 8, 8, 8),
          child: _darkGlassButton(
            tooltip: 'More options',
            icon: Icons.more_vert_rounded,
            onTap: () => _showMainMenu(context),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: _shopPhoto(shop),
            ),
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Color(0x8A020817),
                    ],
                    stops: [0.0, 0.56, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              top: topPadding + toolbarHeight + 10,
              right: 8,
              child: _rightHeroControls(context, shop),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              right: 94,
              child: _shopContactDetails(shop),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopPhoto(ShopModel shop) {
    final imageUrl = shop.shopLogo ?? '';

    if (imageUrl.isEmpty) {
      return Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: Image.asset(
          'assets/img/logo.png',
          width: 86,
          opacity: const AlwaysStoppedAnimation(0.30),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _cyan),
      ),
      errorWidget: (_, __, ___) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const Icon(
          Icons.storefront_rounded,
          color: Colors.white54,
          size: 64,
        ),
      ),
    );
  }

  Widget _profileAvatar(String imageUrl) {
    return Container(
      width: 38,
      height: 38,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [_cyan, Colors.white, _purple]),
      ),
      child: CircleAvatar(
        backgroundColor: const Color(0xFF233454),
        backgroundImage: imageUrl.isEmpty ? null : NetworkImage(imageUrl),
        child: imageUrl.isEmpty
            ? const Icon(Icons.person_rounded, color: Colors.white)
            : null,
      ),
    );
  }

  Widget _darkGlassButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: _darkGlass(radius: 16),
            child: Center(
              child: Icon(icon, color: Colors.white, size: 20),
            ),
          ),
        ),
      ),
    );
  }

  Widget _enquiryButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.toNamed(AppRoutes.productEnquiriesScreen),
          child: Ink(
            width: 50,
            decoration: _darkGlass(radius: 16),
            child: Stack(
              children: [
                const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Enquiries',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF4A55),
                      shape: BoxShape.circle,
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

  Widget _rightHeroControls(BuildContext context, ShopModel shop) {
    return Container(
      width: 76,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: _darkGlass(radius: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.isShopOpen.value ? 'OPEN' : 'CLOSED',
                  style: TextStyle(
                    color: controller.isShopOpen.value
                        ? const Color(0xFF64F59A)
                        : const Color(0xFFFF8B91),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Transform.scale(
                  scale: 0.62,
                  child: Switch(
                    value: controller.isShopOpen.value,
                    onChanged: controller.toggleShopOpen,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    activeColor: Colors.white,
                    activeTrackColor: _green,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFFEF5350),
                    trackOutlineColor:
                    const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _heroAction(
            icon: Icons.campaign_rounded,
            label: 'Announcement',
            onTap: () => ShopFollowerNotificationSheet.show(context),
          ),
          const SizedBox(height: 13),
          _heroAction(
            icon: Icons.photo_library_outlined,
            label: 'Insight',
            onTap: () => Get.to(ViewShopProfileScreen()),
          ),
        ],
      ),
    );
  }

  Widget _heroAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ink(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.28),
                    _purple.withOpacity(0.58),
                    _cyan.withOpacity(0.24),
                  ],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.72)),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withOpacity(0.34),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _darkGlass({required double radius}) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF18305C).withOpacity(0.92),
          const Color(0xFF111E42).withOpacity(0.88),
          _purple.withOpacity(0.40),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.28)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.26),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  Widget _shopContactDetails(ShopModel shop) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 230),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: _darkGlass(radius: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _contactRow(
                icon: Icons.phone_outlined,
                value: shop.shopPhone?.trim().isNotEmpty == true
                    ? shop.shopPhone!.trim()
                    : 'Mobile number not added',
              ),
              const SizedBox(height: 4),
              _contactRow(
                icon: Icons.email_outlined,
                value: shop.email?.trim().isNotEmpty == true
                    ? shop.email!.trim()
                    : 'Email not added',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contactRow({required IconData icon, required String value}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.white),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              height: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Banners
  // ---------------------------------------------------------------------------

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      color: _page.withValues(alpha:0.25),
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: _purple,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  void _openAddBanner(BuildContext context) {
    AddBannerBottomSheet.show(
      context: context,
      onSave: (_) async => controller.refreshData(),
    );
  }

  Widget _bannerCarousel(BuildContext context, Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _emptyPanel(
            icon: Icons.add_photo_alternate_outlined,
            title: 'Create your first banner',
            subtitle: 'Promote offers and new arrivals to your customers.',
            actionLabel: '+ Add Banner',
            onAction: () => _openAddBanner(context),
          ),
        );
      }

      return SizedBox(
        height: 206,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
          physics: const BouncingScrollPhysics(),
          scrollDirection: Axis.horizontal,
          itemCount: controller.banners.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            final imageUrl =
                controller.banners[index]['imageUrl']?.toString() ?? '';
            return _bannerCard(context, imageUrl, size.width * 0.82);
          },
        ),
      );
    });
  }

  Widget _bannerCard(BuildContext context, String imageUrl, double width) {
    return Container(
      width: width,
      decoration: _lightCrystal(radius: 20),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => const ColoredBox(
              color: Color(0xFFE8EDFF),
              child: Center(child: CircularProgressIndicator(color: _purple)),
            ),
            errorWidget: (_, __, ___) => const ColoredBox(
              color: Color(0xFFE8EDFF),
              child: Icon(
                Icons.broken_image_outlined,
                color: _muted,
                size: 42,
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xA6000819)],
                stops: [0.52, 1.0],
              ),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 11,
            child: _pill(
              label: 'Active',
              foreground: const Color(0xFF087A36),
              background: const Color(0xFFDDFCE8),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              child: IconButton(
                tooltip: 'Manage banner',
                icon: const Icon(Icons.edit_rounded, color: _ink, size: 19),
                onPressed: () => _showBannerActions(context, imageUrl),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBannerActions(BuildContext context, String imageUrl) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: _purple,
                  ),
                  title: const Text('Add another banner'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openAddBanner(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Delete banner',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _deleteBanner(imageUrl);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteBanner(String imageUrl) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete banner?'),
        content: const Text('This banner will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await StorageService.deleteShopBanner(imageUrl);
      await FirebaseFirestore.instance
          .collection('shops')
          .doc(ShopGlobal.instance.shopId)
          .update({
        'banners': FieldValue.arrayRemove([imageUrl]),
      });
      controller.banners.removeWhere((item) => item['imageUrl'] == imageUrl);
      ShopGlobal.instance.removeBanner(imageUrl);
      Get.snackbar('Deleted', 'Banner removed successfully');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to delete banner',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Product categories
  // ---------------------------------------------------------------------------

  List<_ProductGroup> _groupProducts(ShopModel shop) {
    final products = controller.recentProducts
        .where((product) => product.isDeleted != true)
        .toList();

    if (products.isEmpty) return const [];

    final configuredCategories = <String>[];
    final shopCategories = shop.shopCategories;
    if (shopCategories != null) {
      for (final category in shopCategories) {
        final value = category.toString().trim();
        if (value.isNotEmpty && !configuredCategories.contains(value)) {
          configuredCategories.add(value);
        }
      }
    }

    final groups = <_ProductGroup>[];
    final assignedIds = <String>{};

    for (final category in configuredCategories) {
      final matches = products.where((product) {
        final productCategories = product.categories;
        if (productCategories == null) return false;
        return productCategories.any(
              (value) => value.toString().trim().toLowerCase() ==
              category.toLowerCase(),
        );
      }).toList();

      if (matches.isNotEmpty) {
        groups.add(
          _ProductGroup(
            title: _categoryLabel(category),
            products: matches,
          ),
        );
        assignedIds.addAll(matches.map((product) => product.productId ?? ''));
      }
    }

    // If the shop category list and product category values are not identical,
    // use every category found on the products so that no category disappears.
    if (groups.isEmpty) {
      final discovered = <String, List<ProductModel>>{};
      for (final product in products) {
        final productCategories = product.categories;
        if (productCategories == null || productCategories.isEmpty) continue;
        for (final rawCategory in productCategories) {
          final category = rawCategory.toString().trim();
          if (category.isEmpty) continue;
          discovered.putIfAbsent(category, () => <ProductModel>[]).add(product);
        }
      }
      for (final entry in discovered.entries) {
        groups.add(
          _ProductGroup(
            title: _categoryLabel(entry.key),
            products: entry.value,
          ),
        );
        assignedIds.addAll(
          entry.value.map((product) => product.productId ?? ''),
        );
      }
    }

    final uncategorized = products.where((product) {
      final id = product.productId ?? '';
      return !assignedIds.contains(id);
    }).toList();

    if (uncategorized.isNotEmpty) {
      groups.add(
        _ProductGroup(title: 'Other Products', products: uncategorized),
      );
    }

    return groups.isEmpty
        ? [_ProductGroup(title: 'Other Products', products: products)]
        : groups;
  }

  String _categoryLabel(String value) {
    const labels = <String, String>{
      'newInArea': 'Newly Known',
      'premium': 'Premium',
      'recommended': 'Recommended',
      'trending': 'Trending',
    };
    if (labels.containsKey(value)) return labels[value]!;

    final spaced = value
        .replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .replaceAll('_', ' ')
        .trim();
    if (spaced.isEmpty) return value;
    return '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }

  List<Widget> _categorySlivers(
      BuildContext context,
      Size size,
      List<_ProductGroup> groups,
      ) {
    final slivers = <Widget>[];

    for (final group in groups) {
      slivers.add(
        SliverToBoxAdapter(
          child: _sectionHeader(
            title: group.title,
            actionLabel: 'View all',
            onAction: () => _showAllCategoryProducts(context, group),
          ),
        ),
      );
      slivers.add(
        SliverToBoxAdapter(
          child: _productRow(context, size, group.products),
        ),
      );
    }

    return slivers;
  }

  Widget _productRow(
      BuildContext context,
      Size size,
      List<ProductModel> products,
      ) {
    final cardWidth = (size.width * 0.68).clamp(238.0, 310.0).toDouble();

    return SizedBox(
      height: 174,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
        physics: const BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return _productCard(context, products[index], cardWidth);
        },
      ),
    );
  }

  Widget _productCard(
      BuildContext context,
      ProductModel product,
      double width,
      ) {
    final productId = product.productId ?? '';
    final inStock = product.generalAttributes?['inStock'] == true;
    final price = product.generalAttributes?['sellingPrice']?.toString() ?? '0';

    return Obx(() {
      final selected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showProductActions(context, product);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: width,
          decoration: _lightCrystal(
            radius: 18,
            selected: selected,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: width * 0.45,
                    height: double.infinity,
                    child: ColoredBox(
                      color: const Color(0xFFF0F2F8),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Color(0xFFB8C0D4),
                              size: 34,
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFFB8C0D4),
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 14, 8, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 26),
                            child: Text(
                              product.productName ?? 'Unnamed product',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 13,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '₹$price',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 7),
                          _pill(
                            label: inStock ? 'In stock' : 'Out of stock',
                            foreground: inStock
                                ? const Color(0xFF087A36)
                                : const Color(0xFFB42318),
                            background: inStock
                                ? const Color(0xFFDDFCE8)
                                : const Color(0xFFFFE3E1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 3,
                right: 3,
                child: IconButton(
                  tooltip: 'Manage product',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.more_vert_rounded, size: 19),
                  onPressed: () => _showProductActions(context, product),
                ),
              ),
              if (selected)
                const Positioned(
                  left: 8,
                  top: 8,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: _purple,
                    child: Icon(Icons.check_rounded, color: Colors.white, size: 16),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _showAllCategoryProducts(
      BuildContext context,
      _ProductGroup group,
      ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 6, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.title,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: group.products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return SizedBox(
                        height: 146,
                        child: _productCard(
                          context,
                          group.products[index],
                          double.infinity,
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Product management
  // ---------------------------------------------------------------------------

  void _showProductActions(BuildContext context, ProductModel product) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final isSpecial = product.isSpecialItem == true;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: const Text('Open product'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Get.to(() => ProductDetailsScreen(product: product));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_all_outlined),
                  title: const Text('Copy product'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _copyProduct(product);
                  },
                ),
                ListTile(
                  leading: Icon(
                    isSpecial ? Icons.star_rounded : Icons.star_border_rounded,
                    color: const Color(0xFFF59E0B),
                  ),
                  title: Text(
                    isSpecial ? 'Remove from Special' : 'Mark as Special',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _toggleSpecial(product);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: const Text('Add to discovery section'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showDiscoverySections(context, product);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.check_circle_outline_rounded),
                  title: const Text('Select multiple'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    controller.isSelectionMode.value = true;
                    controller.toggleSelection(product.productId ?? '');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Delete product',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _deleteProduct(product);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _copyProduct(ProductModel product) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Copy product?'),
        content: Text(
          'Create a duplicate of "${product.productName ?? 'this product'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Copy'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final copied = await controller.firestoreService.copyProduct(product);
      controller.recentProducts.insert(0, copied);
      Get.snackbar('Success', 'Product duplicated');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to copy product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _toggleSpecial(ProductModel product) async {
    final productId = product.productId ?? '';
    if (productId.isEmpty) return;

    final current = product.isSpecialItem == true;
    try {
      await controller.firestoreService.toggleProductSpecial(
        productId,
        current,
      );
      final index = controller.recentProducts.indexWhere(
            (item) => item.productId == productId,
      );
      if (index != -1) {
        controller.recentProducts[index] = controller.recentProducts[index]
            .copyWith(isSpecialItem: !current);
        controller.recentProducts.refresh();
      }
      Get.snackbar(
        'Updated',
        current ? 'Removed from Special' : 'Marked as Special',
      );
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to update product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final productId = product.productId ?? '';
    if (productId.isEmpty) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          'Permanently delete "${product.productName ?? 'this product'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await controller.firestoreService.softDeleteProduct(productId);
      controller.recentProducts.removeWhere(
            (item) => item.productId == productId,
      );
      Get.snackbar('Deleted', 'Product removed');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to delete product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  void _showDiscoverySections(BuildContext context, ProductModel product) {
    final categoryController = Get.isRegistered<ShopProductController>()
        ? Get.find<ShopProductController>()
        : Get.put(ShopProductController());
    final shop = controller.shop.value;
    if (shop == null) return;

    const sections = <Map<String, String>>[
      {'key': 'newInArea', 'label': 'Newly Known'},
      {'key': 'premium', 'label': 'Premium'},
      {'key': 'recommended', 'label': 'Recommended'},
      {'key': 'trending', 'label': 'Trending'},
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Add to discovery section',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                ...sections.map((section) {
                  final key = section['key']!;
                  final used = shop.categoryUsage[key] ?? 0;
                  final limit = shop.categoryLimits[key] ?? 0;
                  final disabled = limit > 0 && used >= limit;

                  return ListTile(
                    enabled: !disabled && !categoryController.isAssigning.value,
                    title: Text(section['label']!),
                    subtitle: Text(
                      limit > 0 ? '$used of $limit used' : '$used used',
                    ),
                    trailing: categoryController.isAssigning.value
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : Icon(
                      disabled
                          ? Icons.lock_outline_rounded
                          : Icons.add_rounded,
                    ),
                    onTap: disabled
                        ? null
                        : () async {
                      final shopId = UserGlobal.instance.shopId;
                      final productId = product.productId;
                      if (shopId == null || productId == null) return;
                      await categoryController.assignCategory(
                        shopId: shopId,
                        productId: productId,
                        categoryName: key,
                      );
                      if (sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                      }
                      await controller.refreshData();
                    },
                  );
                }),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _selectionToolbar() {
    return Container(
      color: const Color(0xFFF0F3FF),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: controller.clearSelection,
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: Text(
              '${controller.selectedProductIds.length} selected',
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            onPressed: controller.copySelected,
            icon: const Icon(Icons.copy_all_outlined),
          ),
          IconButton(
            tooltip: 'Toggle Special',
            onPressed: controller.toggleSpecialForSelected,
            icon: const Icon(Icons.star_outline_rounded),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: controller.deleteSelected,
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Main menu and shared visuals
  // ---------------------------------------------------------------------------

  void _showMainMenu(BuildContext context) {
    showMenu<void>(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 76, 8, 0),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      items: [
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text('Shop Profile'),
            onTap: () {
              Navigator.pop(context);
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: const Text('User Profile'),
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.wallet_outlined),
            title: const Text('Plans & Recharges'),
            onTap: () {
              Navigator.pop(context);
              Get.to(
                    () => PackageSelectionPage(
                  shopId: UserGlobal.instance.shopId!,
                ),
              );
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () {
              Navigator.pop(context);
              controller.logout(context);
            },
          ),
        ),
      ],
    );
  }

  BoxDecoration _lightCrystal({
    required double radius,
    bool selected = false,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          const Color(0xFFFAFBFF),
          _cyan.withOpacity(0.08),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: selected ? _purple : Colors.white,
        width: selected ? 2 : 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF23345F).withOpacity(0.14),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ],
    );
  }

  Widget _pill({
    required String label,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _emptyPanel({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _lightCrystal(radius: 20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: const Color(0xFFE9EDFF),
            child: Icon(icon, color: _purple),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(backgroundColor: _purple),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _emptyPage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _emptyPanel(
          icon: icon,
          title: title,
          subtitle: subtitle,
          actionLabel: 'Try again',
          onAction: controller.refreshData,
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE3E8F2),
      highlightColor: Colors.white,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(height: 560, color: Colors.white),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
*/
/*
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import 'shop_dashboard_controller.dart';

class _PinnedToolbarDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedToolbarDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 54;

  @override
  double get maxExtent => 54;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _PinnedToolbarDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}

class _ProductGroup {
  const _ProductGroup({required this.title, required this.products});

  final String title;
  final List<ProductModel> products;
}

class ShopDashboardScreen extends StatelessWidget {
  ShopDashboardScreen({super.key});

  static const Color _navy = Color(0xFF08162F);
  static const Color _ink = Color(0xFF0F1D3A);
  static const Color _muted = Color(0xFF64748B);
  static const Color _purple = Color(0xFF5D45F5);
  static const Color _cyan = Color(0xFF38C7F3);
  static const Color _green = Color(0xFF27D65B);
  static const Color _page = Color(0xFFF8FAFF);

  final ShopDashboardController controller =
  Get.find<ShopDashboardController>();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.success.withOpacity(0.5),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Container(
        decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Obx(() {
            if (controller.isLoading.value) {
              return _buildLoading();
            }

            final shop = controller.shop.value;
            if (shop == null) {
              return _emptyPage(
                icon: Icons.storefront_outlined,
                title: 'Shop not found',
                subtitle: 'Pull down to try loading your shop again.',
              );
            }

            final groups = _groupProducts(shop);

            return RefreshIndicator(
              color: _purple,
              onRefresh: controller.refreshData,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  _buildPhotoHero(context, size, shop),
                  if (controller.isSelectionMode.value)
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _PinnedToolbarDelegate(
                        child: _selectionToolbar(),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: _sectionWidget(
                      title: 'Banners',
                      actionLabel: '+ Add',
                      onAction: () => _openAddBanner(context),
                      child: _bannerCarousel(context, size),
                    ),
                  ),
                  if (groups.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        child: _emptyPanel(
                          icon: Icons.inventory_2_outlined,
                          title: 'No products yet',
                          subtitle:
                          'Add your first product to start a category section.',
                          actionLabel: '+ Add Product',
                          onAction: controller.openAddProduct,
                        ),
                      ),
                    )
                  else
                    ..._categorySlivers(context, size, groups),
                  const SliverToBoxAdapter(child: SizedBox(height: 48)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Photo-first hero
  // ---------------------------------------------------------------------------

  Widget _buildPhotoHero(
      BuildContext context,
      Size size,
      ShopModel shop,
      ) {
    final topPadding = MediaQuery.paddingOf(context).top;
    const toolbarHeight = kToolbarHeight;
    final expandedHeight = (size.height * 0.48).clamp(390.0, 480.0).toDouble();

    return SliverAppBar(
      pinned: true,
      floating: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      leadingWidth: 58,
      backgroundColor: AppColors.success.withOpacity(0.5),
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.success.withOpacity(0.5),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: _darkGlassButton(
          tooltip: 'Home',
          icon: Icons.home_rounded,
          onTap: () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
        ),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          _profileAvatar(shop.shopLogo ?? ''),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              shop.shopName ?? 'My Shop',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
              ),
            ),
          ),
        ],
      ),
      actions: [
        _enquiryButton(),
        Padding(
          padding: const EdgeInsets.fromLTRB(3, 8, 8, 8),
          child: _darkGlassButton(
            tooltip: 'More options',
            icon: Icons.more_vert_rounded,
            onTap: () => _showMainMenu(context),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: _shopPhoto(shop),
            ),
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Color(0x8A020817),
                    ],
                    stops: [0.0, 0.56, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              top: topPadding + toolbarHeight + 10,
              right: 8,
              child: _rightHeroControls(context, shop),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              right: 94,
              child: _shopContactDetails(shop),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopPhoto(ShopModel shop) {
    final imageUrl = shop.shopLogo ?? '';

    if (imageUrl.isEmpty) {
      return Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: Image.asset(
          'assets/img/logo.png',
          width: 86,
          opacity: const AlwaysStoppedAnimation(0.30),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _cyan),
      ),
      errorWidget: (_, __, ___) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const Icon(
          Icons.storefront_rounded,
          color: Colors.white54,
          size: 64,
        ),
      ),
    );
  }

  Widget _profileAvatar(String imageUrl) {
    return Container(
      width: 38,
      height: 38,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [_cyan, Colors.white, _purple]),
      ),
      child: CircleAvatar(
        backgroundColor: const Color(0xFF233454),
        backgroundImage: imageUrl.isEmpty ? null : NetworkImage(imageUrl),
        child: imageUrl.isEmpty
            ? const Icon(Icons.person_rounded, color: Colors.white)
            : null,
      ),
    );
  }

  Widget _darkGlassButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: _darkGlass(radius: 16),
            child: Center(
              child: Icon(icon, color: Colors.white, size: 20),
            ),
          ),
        ),
      ),
    );
  }

  Widget _enquiryButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.toNamed(AppRoutes.productEnquiriesScreen),
          child: Ink(
            width: 50,
            decoration: _darkGlass(radius: 16),
            child: Stack(
              children: [
                const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Enquiries',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF4A55),
                      shape: BoxShape.circle,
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

  Widget _rightHeroControls(BuildContext context, ShopModel shop) {
    return Container(
      width: 76,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: _darkGlass(radius: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.isShopOpen.value ? 'OPEN' : 'CLOSED',
                  style: TextStyle(
                    color: controller.isShopOpen.value
                        ? const Color(0xFF64F59A)
                        : const Color(0xFFFF8B91),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Transform.scale(
                  scale: 0.62,
                  child: Switch(
                    value: controller.isShopOpen.value,
                    onChanged: controller.toggleShopOpen,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    activeColor: Colors.white,
                    activeTrackColor: _green,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFFEF5350),
                    trackOutlineColor:
                    const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _heroAction(
            icon: Icons.campaign_rounded,
            label: 'Announcement',
            onTap: () => ShopFollowerNotificationSheet.show(context),
          ),
          const SizedBox(height: 13),
          _heroAction(
            icon: Icons.photo_library_outlined,
            label: 'Insight',
            onTap: () => Get.to(ViewShopProfileScreen()),
          ),
        ],
      ),
    );
  }

  Widget _heroAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ink(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.28),
                    _purple.withOpacity(0.58),
                    _cyan.withOpacity(0.24),
                  ],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.72)),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withOpacity(0.34),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _darkGlass({required double radius}) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF18305C).withOpacity(0.92),
          const Color(0xFF111E42).withOpacity(0.88),
          _purple.withOpacity(0.40),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.28)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.26),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  Widget _shopContactDetails(ShopModel shop) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 230),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: _darkGlass(radius: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _contactRow(
                icon: Icons.phone_outlined,
                value: shop.shopPhone?.trim().isNotEmpty == true
                    ? shop.shopPhone!.trim()
                    : 'Mobile number not added',
              ),
              const SizedBox(height: 4),
              _contactRow(
                icon: Icons.email_outlined,
                value: shop.email?.trim().isNotEmpty == true
                    ? shop.email!.trim()
                    : 'Email not added',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contactRow({required IconData icon, required String value}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.white),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              height: 1.1,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Banners
  // ---------------------------------------------------------------------------

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: _purple,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _sectionWidget({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.62),
            Colors.white.withOpacity(0.38),
            _cyan.withOpacity(0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.68)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF23345F).withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: title,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          child,
        ],
      ),
    );
  }

  void _openAddBanner(BuildContext context) {
    AddBannerBottomSheet.show(
      context: context,
      onSave: (_) async => controller.refreshData(),
    );
  }

  Widget _bannerCarousel(BuildContext context, Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _emptyPanel(
            icon: Icons.add_photo_alternate_outlined,
            title: 'Create your first banner',
            subtitle: 'Promote offers and new arrivals to your customers.',
            actionLabel: '+ Add Banner',
            onAction: () => _openAddBanner(context),
          ),
        );
      }

      return SizedBox(
        height: 206,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
          physics: const BouncingScrollPhysics(),
          scrollDirection: Axis.horizontal,
          itemCount: controller.banners.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            final imageUrl =
                controller.banners[index]['imageUrl']?.toString() ?? '';
            return _bannerCard(context, imageUrl, size.width * 0.82);
          },
        ),
      );
    });
  }

  Widget _bannerCard(BuildContext context, String imageUrl, double width) {
    return Container(
      width: width,
      decoration: _lightCrystal(radius: 20),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => const ColoredBox(
              color: Color(0xFFE8EDFF),
              child: Center(child: CircularProgressIndicator(color: _purple)),
            ),
            errorWidget: (_, __, ___) => const ColoredBox(
              color: Color(0xFFE8EDFF),
              child: Icon(
                Icons.broken_image_outlined,
                color: _muted,
                size: 42,
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xA6000819)],
                stops: [0.52, 1.0],
              ),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 11,
            child: _pill(
              label: 'Active',
              foreground: const Color(0xFF087A36),
              background: const Color(0xFFDDFCE8),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
              child: IconButton(
                tooltip: 'Manage banner',
                icon: const Icon(Icons.edit_rounded, color: _ink, size: 19),
                onPressed: () => _showBannerActions(context, imageUrl),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBannerActions(BuildContext context, String imageUrl) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: _purple,
                  ),
                  title: const Text('Add another banner'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openAddBanner(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Delete banner',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _deleteBanner(imageUrl);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _deleteBanner(String imageUrl) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete banner?'),
        content: const Text('This banner will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await StorageService.deleteShopBanner(imageUrl);
      await FirebaseFirestore.instance
          .collection('shops')
          .doc(ShopGlobal.instance.shopId)
          .update({
        'banners': FieldValue.arrayRemove([imageUrl]),
      });
      controller.banners.removeWhere((item) => item['imageUrl'] == imageUrl);
      ShopGlobal.instance.removeBanner(imageUrl);
      Get.snackbar('Deleted', 'Banner removed successfully');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to delete banner',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Product categories
  // ---------------------------------------------------------------------------

  List<_ProductGroup> _groupProducts(ShopModel shop) {
    final products = controller.recentProducts
        .where((product) => product.isDeleted != true)
        .toList();

    if (products.isEmpty) return const [];

    final configuredCategories = <String>[];
    final shopCategories = shop.shopCategories;
    if (shopCategories != null) {
      for (final category in shopCategories) {
        final value = category.toString().trim();
        if (value.isNotEmpty && !configuredCategories.contains(value)) {
          configuredCategories.add(value);
        }
      }
    }

    final groups = <_ProductGroup>[];
    final assignedIds = <String>{};

    for (final category in configuredCategories) {
      final matches = products.where((product) {
        final productCategories = product.categories;
        if (productCategories == null) return false;
        return productCategories.any(
              (value) => value.toString().trim().toLowerCase() ==
              category.toLowerCase(),
        );
      }).toList();

      if (matches.isNotEmpty) {
        groups.add(
          _ProductGroup(
            title: _categoryLabel(category),
            products: matches,
          ),
        );
        assignedIds.addAll(matches.map((product) => product.productId ?? ''));
      }
    }

    // If the shop category list and product category values are not identical,
    // use every category found on the products so that no category disappears.
    if (groups.isEmpty) {
      final discovered = <String, List<ProductModel>>{};
      for (final product in products) {
        final productCategories = product.categories;
        if (productCategories == null || productCategories.isEmpty) continue;
        for (final rawCategory in productCategories) {
          final category = rawCategory.toString().trim();
          if (category.isEmpty) continue;
          discovered.putIfAbsent(category, () => <ProductModel>[]).add(product);
        }
      }
      for (final entry in discovered.entries) {
        groups.add(
          _ProductGroup(
            title: _categoryLabel(entry.key),
            products: entry.value,
          ),
        );
        assignedIds.addAll(
          entry.value.map((product) => product.productId ?? ''),
        );
      }
    }

    final uncategorized = products.where((product) {
      final id = product.productId ?? '';
      return !assignedIds.contains(id);
    }).toList();

    if (uncategorized.isNotEmpty) {
      groups.add(
        _ProductGroup(title: 'Other Products', products: uncategorized),
      );
    }

    return groups.isEmpty
        ? [_ProductGroup(title: 'Other Products', products: products)]
        : groups;
  }

  String _categoryLabel(String value) {
    const labels = <String, String>{
      'newInArea': 'Newly Known',
      'premium': 'Premium',
      'recommended': 'Recommended',
      'trending': 'Trending',
    };
    if (labels.containsKey(value)) return labels[value]!;

    final spaced = value
        .replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
    )
        .replaceAll('_', ' ')
        .trim();
    if (spaced.isEmpty) return value;
    return '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }

  List<Widget> _categorySlivers(
      BuildContext context,
      Size size,
      List<_ProductGroup> groups,
      ) {
    final slivers = <Widget>[];

    for (final group in groups) {
      slivers.add(
        SliverToBoxAdapter(
          child: _sectionWidget(
            title: group.title,
            actionLabel: 'View all',
            onAction: () => _showAllCategoryProducts(context, group),
            child: _productRow(context, size, group.products),
          ),
        ),
      );
    }

    return slivers;
  }

  Widget _productRow(
      BuildContext context,
      Size size,
      List<ProductModel> products,
      ) {
    final cardWidth = (size.width * 0.68).clamp(238.0, 310.0).toDouble();

    return SizedBox(
      height: 174,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
        physics: const BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return _productCard(context, products[index], cardWidth);
        },
      ),
    );
  }

  Widget _productCard(
      BuildContext context,
      ProductModel product,
      double width,
      ) {
    final productId = product.productId ?? '';
    final inStock = product.generalAttributes?['inStock'] == true;
    final price = product.generalAttributes?['sellingPrice']?.toString() ?? '0';

    return Obx(() {
      final selected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showProductActions(context, product);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: width,
          decoration: _lightCrystal(
            radius: 18,
            selected: selected,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: width * 0.45,
                    height: double.infinity,
                    child: ColoredBox(
                      color: const Color(0xFFF0F2F8),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Color(0xFFB8C0D4),
                              size: 34,
                            ),
                          ),
                          errorWidget: (_, __, ___) => const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFFB8C0D4),
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 14, 8, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 26),
                            child: Text(
                              product.productName ?? 'Unnamed product',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 13,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '₹$price',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 7),
                          _pill(
                            label: inStock ? 'In stock' : 'Out of stock',
                            foreground: inStock
                                ? const Color(0xFF087A36)
                                : const Color(0xFFB42318),
                            background: inStock
                                ? const Color(0xFFDDFCE8)
                                : const Color(0xFFFFE3E1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 3,
                right: 3,
                child: IconButton(
                  tooltip: 'Manage product',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.more_vert_rounded, size: 19),
                  onPressed: () => _showProductActions(context, product),
                ),
              ),
              if (selected)
                const Positioned(
                  left: 8,
                  top: 8,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: _purple,
                    child: Icon(Icons.check_rounded, color: Colors.white, size: 16),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _showAllCategoryProducts(
      BuildContext context,
      _ProductGroup group,
      ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 6, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.title,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: group.products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return SizedBox(
                        height: 146,
                        child: _productCard(
                          context,
                          group.products[index],
                          double.infinity,
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Product management
  // ---------------------------------------------------------------------------

  void _showProductActions(BuildContext context, ProductModel product) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final isSpecial = product.isSpecialItem == true;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: const Text('Open product'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Get.to(() => ProductDetailsScreen(product: product));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_all_outlined),
                  title: const Text('Copy product'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _copyProduct(product);
                  },
                ),
                ListTile(
                  leading: Icon(
                    isSpecial ? Icons.star_rounded : Icons.star_border_rounded,
                    color: const Color(0xFFF59E0B),
                  ),
                  title: Text(
                    isSpecial ? 'Remove from Special' : 'Mark as Special',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _toggleSpecial(product);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: const Text('Add to discovery section'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showDiscoverySections(context, product);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.check_circle_outline_rounded),
                  title: const Text('Select multiple'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    controller.isSelectionMode.value = true;
                    controller.toggleSelection(product.productId ?? '');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Delete product',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _deleteProduct(product);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _copyProduct(ProductModel product) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Copy product?'),
        content: Text(
          'Create a duplicate of "${product.productName ?? 'this product'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Copy'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final copied = await controller.firestoreService.copyProduct(product);
      controller.recentProducts.insert(0, copied);
      Get.snackbar('Success', 'Product duplicated');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to copy product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _toggleSpecial(ProductModel product) async {
    final productId = product.productId ?? '';
    if (productId.isEmpty) return;

    final current = product.isSpecialItem == true;
    try {
      await controller.firestoreService.toggleProductSpecial(
        productId,
        current,
      );
      final index = controller.recentProducts.indexWhere(
            (item) => item.productId == productId,
      );
      if (index != -1) {
        controller.recentProducts[index] = controller.recentProducts[index]
            .copyWith(isSpecialItem: !current);
        controller.recentProducts.refresh();
      }
      Get.snackbar(
        'Updated',
        current ? 'Removed from Special' : 'Marked as Special',
      );
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to update product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final productId = product.productId ?? '';
    if (productId.isEmpty) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          'Permanently delete "${product.productName ?? 'this product'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await controller.firestoreService.softDeleteProduct(productId);
      controller.recentProducts.removeWhere(
            (item) => item.productId == productId,
      );
      Get.snackbar('Deleted', 'Product removed');
    } catch (_) {
      Get.snackbar(
        'Error',
        'Failed to delete product',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  void _showDiscoverySections(BuildContext context, ProductModel product) {
    final categoryController = Get.isRegistered<ShopProductController>()
        ? Get.find<ShopProductController>()
        : Get.put(ShopProductController());
    final shop = controller.shop.value;
    if (shop == null) return;

    const sections = <Map<String, String>>[
      {'key': 'newInArea', 'label': 'Newly Known'},
      {'key': 'premium', 'label': 'Premium'},
      {'key': 'recommended', 'label': 'Recommended'},
      {'key': 'trending', 'label': 'Trending'},
    ];

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _page,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Add to discovery section',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                ...sections.map((section) {
                  final key = section['key']!;
                  final used = shop.categoryUsage[key] ?? 0;
                  final limit = shop.categoryLimits[key] ?? 0;
                  final disabled = limit > 0 && used >= limit;

                  return ListTile(
                    enabled: !disabled && !categoryController.isAssigning.value,
                    title: Text(section['label']!),
                    subtitle: Text(
                      limit > 0 ? '$used of $limit used' : '$used used',
                    ),
                    trailing: categoryController.isAssigning.value
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : Icon(
                      disabled
                          ? Icons.lock_outline_rounded
                          : Icons.add_rounded,
                    ),
                    onTap: disabled
                        ? null
                        : () async {
                      final shopId = UserGlobal.instance.shopId;
                      final productId = product.productId;
                      if (shopId == null || productId == null) return;
                      await categoryController.assignCategory(
                        shopId: shopId,
                        productId: productId,
                        categoryName: key,
                      );
                      if (sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                      }
                      await controller.refreshData();
                    },
                  );
                }),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _selectionToolbar() {
    return Container(
      color: const Color(0xFFF0F3FF),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: controller.clearSelection,
            icon: const Icon(Icons.close_rounded),
          ),
          Expanded(
            child: Text(
              '${controller.selectedProductIds.length} selected',
              style: const TextStyle(
                color: _ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            onPressed: controller.copySelected,
            icon: const Icon(Icons.copy_all_outlined),
          ),
          IconButton(
            tooltip: 'Toggle Special',
            onPressed: controller.toggleSpecialForSelected,
            icon: const Icon(Icons.star_outline_rounded),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: controller.deleteSelected,
            icon: const Icon(Icons.delete_outline, color: Colors.red),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Main menu and shared visuals
  // ---------------------------------------------------------------------------

  void _showMainMenu(BuildContext context) {
    showMenu<void>(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 76, 8, 0),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      items: [
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text('Shop Profile'),
            onTap: () {
              Navigator.pop(context);
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: const Text('User Profile'),
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.wallet_outlined),
            title: const Text('Plans & Recharges'),
            onTap: () {
              Navigator.pop(context);
              Get.to(
                    () => PackageSelectionPage(
                  shopId: UserGlobal.instance.shopId!,
                ),
              );
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('Settings'),
            onTap: () {
              Navigator.pop(context);
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem<void>(
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
            onTap: () {
              Navigator.pop(context);
              controller.logout(context);
            },
          ),
        ),
      ],
    );
  }

  BoxDecoration _lightCrystal({
    required double radius,
    bool selected = false,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white,
          const Color(0xFFFAFBFF),
          _cyan.withOpacity(0.08),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: selected ? _purple : Colors.white,
        width: selected ? 2 : 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF23345F).withOpacity(0.14),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ],
    );
  }

  Widget _pill({
    required String label,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _emptyPanel({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _lightCrystal(radius: 20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: const Color(0xFFE9EDFF),
            child: Icon(icon, color: _purple),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(backgroundColor: _purple),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _emptyPage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _emptyPanel(
          icon: icon,
          title: title,
          subtitle: subtitle,
          actionLabel: 'Try again',
          onAction: controller.refreshData,
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE3E8F2),
      highlightColor: Colors.white,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(height: 560, color: Colors.white),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
*/
/*
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(color: Colors.white, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  static const Color _ink = Color(0xFF0F1D3A);
  static const Color _purple = Color(0xFF5D45F5);
  static const Color _cyan = Color(0xFF38C7F3);
  static const Color _green = Color(0xFF27D65B);

  final controller = Get.find<ShopDashboardController>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Obx(() {
          if (controller.isLoading.value) return _buildShimmerUI(size);

          final shopData = controller.shop.value;
          if (shopData == null) {
            return const Center(child: Text("Shop not found"));
          }

          return RefreshIndicator(
            onRefresh: controller.refreshData,
            child: CustomScrollView(
              slivers: [
                // Main AppBar
                _buildSliverAppBar(context, size, shopData),

                // Selection Mode Toolbar - Pinned below AppBar when active
                Obx(
                      () =>
                  controller.isSelectionMode.value
                      ? _buildNewStickySectionHeader(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      color: AppColors.primary.withOpacity(0.1),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: controller.clearSelection,
                          ),
                          Text(
                            "${controller.selectedProductIds.length} selected",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.copy),
                            onPressed: controller.copySelected,
                            tooltip: "Copy",
                          ),
                          IconButton(
                            icon: const Icon(Icons.star),
                            onPressed:
                            controller.toggleSpecialForSelected,
                            tooltip: "Toggle Special",
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                            ),
                            onPressed: controller.deleteSelected,
                            tooltip: "Delete",
                          ),
                        ],
                      ),
                    ),
                  )
                      : const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
                // === BANNERS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: "Banners",
                    actionLabel: "+ Add Banner",
                    onAction: () {
                      AddBannerBottomSheet.show(
                        context: context,
                        onSave: (_) async => controller.refreshData(),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildBannerSection(size),
                    ),
                  ),
                ),

                /// Dynamic Category Sections
                ..._buildCategorySlivers(size),

                // === SPECIAL PRODUCTS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: "Special Products",
                    actionLabel: "+ Add Product",
                    onAction: controller.openAddProduct,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildSpecialProductsSection(size),
                    ),
                  ),
                ),

                // === ALL PRODUCTS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: controller.allProductLimit > 0
                        ? "All Products (${controller.totalProducts.value}/${controller.allProductLimit})"
                        : "All Products",
                    actionLabel: "+ Add Product",
                    onAction: controller.openAddProduct,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildAllProductsSection(size),
                    ),
                  ),
                ),

                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: _purple,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _sectionWidget({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.62),
            Colors.white.withOpacity(0.38),
            _cyan.withOpacity(0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.68)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF23345F).withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: title,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Size size, ShopModel shop) {
    final topPadding = MediaQuery.paddingOf(context).top;
    const toolbarHeight = kToolbarHeight;
    final expandedHeight = (size.height * 0.48).clamp(390.0, 480.0).toDouble();

    return SliverAppBar(
      pinned: true,
      floating: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      leadingWidth: 58,
      backgroundColor: AppColors.success.withOpacity(0.5),
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.success.withOpacity(0.5),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: _darkGlassButton(
          tooltip: 'Home',
          icon: Icons.home_rounded,
          onTap: () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
        ),
      ),
      titleSpacing: 0,
      title: Text(
        shop.shopName ?? 'My Shop',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          height: 1,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.25,
        ),
      ),
      actions: [
        _enquiryButton(),
        Padding(
          padding: const EdgeInsets.fromLTRB(3, 8, 8, 8),
          child: _darkGlassButton(
            tooltip: 'More options',
            icon: Icons.more_vert_rounded,
            onTap: () => _showMenuPopup(context),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: _shopPhoto(shop),
            ),
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Color(0x8A020817),
                    ],
                    stops: [0.0, 0.56, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              top: topPadding + toolbarHeight + 10,
              right: 8,
              child: _rightHeroControls(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopPhoto(ShopModel shop) {
    final imageUrl = shop.shopLogo ?? '';

    if (imageUrl.isEmpty) {
      return Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: Image.asset(
          'assets/img/logo.png',
          width: 86,
          opacity: const AlwaysStoppedAnimation(0.30),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _cyan),
      ),
      errorWidget: (_, __, ___) => Container(
        color: const Color(0xFF111827),
        alignment: Alignment.center,
        child: const Icon(
          Icons.storefront_rounded,
          color: Colors.white54,
          size: 64,
        ),
      ),
    );
  }

  Widget _darkGlassButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: _darkGlass(radius: 16),
            child: Center(
              child: Icon(icon, color: Colors.white, size: 20),
            ),
          ),
        ),
      ),
    );
  }

  Widget _enquiryButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.toNamed(AppRoutes.productEnquiriesScreen),
          child: Ink(
            width: 50,
            decoration: _darkGlass(radius: 16),
            child: Stack(
              children: [
                const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Enquiries',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF4A55),
                      shape: BoxShape.circle,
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

  Widget _rightHeroControls(BuildContext context) {
    return Container(
      width: 76,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: _darkGlass(radius: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.isShopOpen.value ? 'OPEN' : 'CLOSED',
                  style: TextStyle(
                    color: controller.isShopOpen.value
                        ? const Color(0xFF64F59A)
                        : const Color(0xFFFF8B91),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Transform.scale(
                  scale: 0.62,
                  child: Switch(
                    value: controller.isShopOpen.value,
                    onChanged: controller.toggleShopOpen,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    activeColor: Colors.white,
                    activeTrackColor: _green,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: const Color(0xFFEF5350),
                    trackOutlineColor:
                    const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _heroAction(
            icon: Icons.campaign_rounded,
            label: 'Announcement',
            onTap: () => ShopFollowerNotificationSheet.show(context),
          ),
          const SizedBox(height: 13),
          _heroAction(
            icon: Icons.photo_library_outlined,
            label: 'Insight',
            onTap: () => Get.to(ViewShopProfileScreen()),
          ),
        ],
      ),
    );
  }

  Widget _heroAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ink(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.28),
                    _purple.withOpacity(0.58),
                    _cyan.withOpacity(0.24),
                  ],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.72)),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withOpacity(0.34),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _darkGlass({required double radius}) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF18305C).withOpacity(0.92),
          const Color(0xFF111E42).withOpacity(0.88),
          _purple.withOpacity(0.40),
        ],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.28)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.26),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10),
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "No banners added yet",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.8,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                            'banners': FieldValue.arrayRemove([imageUrl]),
                          });

                          // 3. Update local state
                          controller.banners.removeWhere(
                                (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/img/logo.png", // Your app logo

                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.6),
                          ),
                        ),
                      ),
                      errorWidget:
                          (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.grey.shade600,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Failed to load",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts =
      controller.recentProducts
          .where((p) => (p.isSpecialItem == true) && (p.isDeleted != true))
          .toList();

      if (specialProducts.isEmpty) {
        return Container(
          height: 150, // Slightly taller for better empty state
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Center(
            child: Text(
              "No special products yet",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Filter out deleted products
      final activeProducts =
      controller.recentProducts.where((p) => p.isDeleted != true).toList();

      if (activeProducts.isEmpty) {
        return Column(
          children: [
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Center(
                child: Text(
                  "No products yet",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 05,
            crossAxisSpacing: 0,
            childAspectRatio: 0.55,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId =
        product.productId ?? ''; // Ensure product has unique ID

    return Obx(() {
      final isSelected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (LongPressStartDetails details) {
          // Capture the exact position of long press
          // THIS IS SAFE — globalPosition is always valid
          HapticFeedback.mediumImpact(); // Add this at the top
          final Offset tapPosition = details.globalPosition;

          // Only show context menu if NOT in selection mode
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(context, product, productId, tapPosition);
          } else {
            // If already in selection mode, just toggle selection
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
            isSelected
                ? Border.all(color: AppColors.primary, width: 0.5)
                : null,
            boxShadow:
            isSelected
                ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 2,
              ),
            ]
                : null,
          ),
          child: Card(
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Product Image Section
                  Expanded(
                    flex: 6,
                    child: Stack(
                      children: [
                        // Main Product Image
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: Container(
                            width: double.infinity,
                            color: Colors.white,
                            child: CachedNetworkImage(
                              imageUrl: product.mainImage ?? '',
                              fit: BoxFit.contain,
                              placeholder:
                                  (_, __) => Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                              errorWidget:
                                  (_, __, ___) => Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Special Item Badge
                        if (product.isSpecialItem == true)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amber.shade600,
                                    Colors.amber.shade400,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.4),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Stock Status Badge
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(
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
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 6,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Product Details Section
                  Expanded(
                    flex: 4,

                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightPrimary,
                        borderRadius: BorderRadius.only(
                          bottomRight: Radius.circular(10),
                          bottomLeft: Radius.circular(10),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Product Name
                            Flexible(
                              child: Center(
                                child: Text(
                                  product.productName ?? 'Unnamed Product',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),

                            SizedBox(height: 6),

                            // Price Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Selling Price
                                Flexible(
                                  child: Text(
                                    '₹${product.generalAttributes?['sellingPrice'] ?? '0'}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),

                                // View Details Icon
                                Container(
                                  padding: EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 10,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    });
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                color: Colors.white,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(size.width * 0.04),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(10),
                        bottomRight: Radius.circular(10),
                      ),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.wallet),
            title: const Text("Plans & Recharges"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(
                    () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
              );
            },
          ),
        ),

        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
      BuildContext context,
      dynamic product,
      String productId,
      Offset tapPosition, // The position where user long-pressed
      ) {
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                        "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
              currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
              currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                        "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                          currentSpecial
                              ? Colors.orange.shade700
                              : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                      (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                        "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                      (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),

        ///  Category implementation
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products =
      controller.recentProducts
          .where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      )
          .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }


  List<Widget> _buildCategorySlivers(Size size) {
    final List<String> productCategories = [
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
      /// 🔍 Check if products exist for this category
      final products = controller.recentProducts.where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      );

      return products.isNotEmpty;
    })
        .map((category) {
      return SliverToBoxAdapter(
        child: _sectionWidget(
          title: category.capitalizeFirst ?? "",
          actionLabel: "+ Add Product",
          onAction: controller.openAddProduct,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildCategoryProductsSection(size, category),
          ),
        ),
      );
    })
        .toList();}*/

/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(color: Colors.white, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  static const Color _ink = Color(0xFF0F1D3A);
  static const Color _cyan = Color(0xFF38C7F3);
  static const Color _green = Color(0xFF27D65B);

  final controller = Get.find<ShopDashboardController>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Obx(() {
          if (controller.isLoading.value) return _buildShimmerUI(size);

          final shopData = controller.shop.value;
          if (shopData == null) {
            return const Center(child: Text("Shop not found"));
          }

          return RefreshIndicator(
            onRefresh: controller.refreshData,
            child: CustomScrollView(
              slivers: [
                // Main AppBar
                _buildSliverAppBar(context, size, shopData),

                // Selection Mode Toolbar - Pinned below AppBar when active
                Obx(
                      () =>
                  controller.isSelectionMode.value
                      ? _buildNewStickySectionHeader(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      color: AppColors.primary.withOpacity(0.1),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: controller.clearSelection,
                          ),
                          Text(
                            "${controller.selectedProductIds.length} selected",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.copy),
                            onPressed: controller.copySelected,
                            tooltip: "Copy",
                          ),
                          IconButton(
                            icon: const Icon(Icons.star),
                            onPressed:
                            controller.toggleSpecialForSelected,
                            tooltip: "Toggle Special",
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                            ),
                            onPressed: controller.deleteSelected,
                            tooltip: "Delete",
                          ),
                        ],
                      ),
                    ),
                  )
                      : const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
                // === BANNERS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: "Banners",
                    actionLabel: "+ Add Banner",
                    onAction: () {
                      AddBannerBottomSheet.show(
                        context: context,
                        onSave: (_) async => controller.refreshData(),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildBannerSection(size),
                    ),
                  ),
                ),

                /// Dynamic Category Sections
                ..._buildCategorySlivers(size),

                // === SPECIAL PRODUCTS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: "Special Products",
                    actionLabel: "+ Add Product",
                    onAction: controller.openAddProduct,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildSpecialProductsSection(size),
                    ),
                  ),
                ),

                // === ALL PRODUCTS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: controller.allProductLimit > 0
                        ? "All Products (${controller.totalProducts.value}/${controller.allProductLimit})"
                        : "All Products",
                    actionLabel: "+ Add Product",
                    onAction: controller.openAddProduct,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildAllProductsSection(size),
                    ),
                  ),
                ),

                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _sectionWidget({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 3, 1, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: title,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Size size, ShopModel shop) {
    final topPadding = MediaQuery.paddingOf(context).top;
    const toolbarHeight = kToolbarHeight;
    final expandedHeight = (size.height * 0.48).clamp(390.0, 480.0).toDouble();

    return SliverAppBar(
      pinned: true,
      floating: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      leadingWidth: 58,
      backgroundColor: AppColors.success.withOpacity(0.5),
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.success.withOpacity(0.5),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          tooltip: 'Home',
          icon: Icon(
            Icons.home_rounded,
            color: Colors.blue.shade700,
            size: 20,
          ),
          onPressed: () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
        ),
      ),
      titleSpacing: 4,
      title: Row(
        children: [
          _profileAvatar(shop.shopLogo ?? ''),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              shop.shopName ?? 'My Shop',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.25,
              ),
            ),
          ),
        ],
      ),
      actions: [
        _appBarButton(
          tooltip: 'Product Enquiries',
          icon: Icons.chat_bubble_outline_rounded,
          onTap: () => Get.toNamed(AppRoutes.productEnquiriesScreen),
        ),
        const SizedBox(width: 8),
        _appBarButton(
          tooltip: 'More options',
          icon: Icons.more_vert_rounded,
          onTap: () => _showMenuPopup(context),
        ),
        const SizedBox(width: 10),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: _shopPhoto(shop),
            ),
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.58),
                    ],
                    stops: const [0.0, 0.58, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              top: topPadding + toolbarHeight + 10,
              right: 8,
              child: _rightHeroControls(context),
            ),
            Positioned(
              left: 12,
              right: 98,
              bottom: 12,
              child: _shopContactDetails(shop),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileAvatar(String imageUrl) {
    return Container(
      width: 36,
      height: 36,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: CircleAvatar(
        backgroundColor: Colors.grey.shade200,
        backgroundImage: imageUrl.isEmpty ? null : NetworkImage(imageUrl),
        child: imageUrl.isEmpty
            ? Icon(
          Icons.storefront_rounded,
          color: Colors.blue.shade700,
          size: 19,
        )
            : null,
      ),
    );
  }

  Widget _appBarButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: Colors.blue.shade700, size: 21),
        onPressed: onTap,
      ),
    );
  }

  Widget _shopPhoto(ShopModel shop) {
    final imageUrl = shop.shopLogo ?? '';

    if (imageUrl.isEmpty) {
      return Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: Image.asset(
          'assets/img/logo.png',
          width: 86,
          opacity: const AlwaysStoppedAnimation(0.22),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _cyan),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: Icon(
          Icons.storefront_rounded,
          color: Colors.grey.shade500,
          size: 64,
        ),
      ),
    );
  }

  Widget _rightHeroControls(BuildContext context) {
    return Container(
      width: 80,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Obx(
                () => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.isShopOpen.value ? 'OPEN' : 'CLOSED',
                  style: TextStyle(
                    color: controller.isShopOpen.value
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Transform.scale(
                  scale: 0.62,
                  child: Switch(
                    value: controller.isShopOpen.value,
                    onChanged: controller.toggleShopOpen,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    activeColor: Colors.white,
                    activeTrackColor: _green,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: Colors.red.shade400,
                    trackOutlineColor:
                    const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _heroAction(
            icon: Icons.campaign_outlined,
            label: 'Announcement',
            onTap: () => ShopFollowerNotificationSheet.show(context),
          ),
          const SizedBox(height: 12),
          _heroAction(
            icon: Icons.insights_outlined,
            label: 'Insight',
            onTap: () => Get.to(ViewShopProfileScreen()),
          ),
        ],
      ),
    );
  }

  Widget _heroAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.18),
                ),
              ),
              child: Icon(
                icon,
                color: Colors.blue.shade700,
                size: 20,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopContactDetails(ShopModel shop) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _contactRow(
          icon: Icons.phone_outlined,
          value: shop.shopPhone?.trim().isNotEmpty == true
              ? shop.shopPhone!.trim()
              : 'Mobile number not added',
        ),
        const SizedBox(height: 5),
        _contactRow(
          icon: Icons.email_outlined,
          value: shop.email?.trim().isNotEmpty == true
              ? shop.email!.trim()
              : 'Email not added',
        ),
      ],
    );
  }

  Widget _contactRow({
    required IconData icon,
    required String value,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "No banners added yet",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.8,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                            'banners': FieldValue.arrayRemove([imageUrl]),
                          });

                          // 3. Update local state
                          controller.banners.removeWhere(
                                (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/img/logo.png", // Your app logo

                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.6),
                          ),
                        ),
                      ),
                      errorWidget:
                          (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.grey.shade600,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Failed to load",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts =
      controller.recentProducts
          .where((p) => (p.isSpecialItem == true) && (p.isDeleted != true))
          .toList();

      if (specialProducts.isEmpty) {
        return Container(
          height: 150, // Slightly taller for better empty state
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Center(
            child: Text(
              "No special products yet",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Filter out deleted products
      final activeProducts =
      controller.recentProducts.where((p) => p.isDeleted != true).toList();

      if (activeProducts.isEmpty) {
        return Column(
          children: [
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Center(
                child: Text(
                  "No products yet",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 05,
            crossAxisSpacing: 0,
            childAspectRatio: 0.55,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId =
        product.productId ?? ''; // Ensure product has unique ID

    return Obx(() {
      final isSelected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (LongPressStartDetails details) {
          // Capture the exact position of long press
          // THIS IS SAFE — globalPosition is always valid
          HapticFeedback.mediumImpact(); // Add this at the top
          final Offset tapPosition = details.globalPosition;

          // Only show context menu if NOT in selection mode
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(context, product, productId, tapPosition);
          } else {
            // If already in selection mode, just toggle selection
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
            isSelected
                ? Border.all(color: AppColors.primary, width: 0.5)
                : null,
            boxShadow:
            isSelected
                ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 2,
              ),
            ]
                : null,
          ),
          child: Card(
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Product Image Section
                  Expanded(
                    flex: 6,
                    child: Stack(
                      children: [
                        // Main Product Image
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: Container(
                            width: double.infinity,
                            color: Colors.white,
                            child: CachedNetworkImage(
                              imageUrl: product.mainImage ?? '',
                              fit: BoxFit.contain,
                              placeholder:
                                  (_, __) => Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                              errorWidget:
                                  (_, __, ___) => Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Special Item Badge
                        if (product.isSpecialItem == true)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amber.shade600,
                                    Colors.amber.shade400,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.4),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Stock Status Badge
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(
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
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 6,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Product Details Section
                  Expanded(
                    flex: 4,

                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightPrimary,
                        borderRadius: BorderRadius.only(
                          bottomRight: Radius.circular(10),
                          bottomLeft: Radius.circular(10),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Product Name
                            Flexible(
                              child: Center(
                                child: Text(
                                  product.productName ?? 'Unnamed Product',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),

                            SizedBox(height: 6),

                            // Price Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Selling Price
                                Flexible(
                                  child: Text(
                                    '₹${product.generalAttributes?['sellingPrice'] ?? '0'}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),

                                // View Details Icon
                                Container(
                                  padding: EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 10,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    });
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                color: Colors.white,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(size.width * 0.04),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(10),
                        bottomRight: Radius.circular(10),
                      ),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.wallet),
            title: const Text("Plans & Recharges"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(
                    () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
              );
            },
          ),
        ),

        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
      BuildContext context,
      dynamic product,
      String productId,
      Offset tapPosition, // The position where user long-pressed
      ) {
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                        "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
              currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
              currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                        "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                          currentSpecial
                              ? Colors.orange.shade700
                              : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                      (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                        "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                      (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),

        ///  Category implementation
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products =
      controller.recentProducts
          .where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      )
          .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }


  List<Widget> _buildCategorySlivers(Size size) {
    final List<String> productCategories = [
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
      /// 🔍 Check if products exist for this category
      final products = controller.recentProducts.where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      );

      return products.isNotEmpty;
    })
        .map((category) {
      return SliverToBoxAdapter(
        child: _sectionWidget(
          title: category.capitalizeFirst ?? "",
          actionLabel: "+ Add Product",
          onAction: controller.openAddProduct,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildCategoryProductsSection(size, category),
          ),
        ),
      );
    })
        .toList();
  }
}*/

/*import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../shop_recharge/recharge_page.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _TimedShopInfoOverlay extends StatefulWidget {
  const _TimedShopInfoOverlay({
    required this.shopName,
    required this.shopId,
    required this.child,
  });

  final String shopName;
  final String? shopId;
  final Widget child;

  @override
  State<_TimedShopInfoOverlay> createState() =>
      _TimedShopInfoOverlayState();
}

class _TimedShopInfoOverlayState extends State<_TimedShopInfoOverlay> {
  Timer? _hideTimer;
  bool _showDetails = false;
  bool _isLoadingAddress = false;
  String _address = '';

  void _showShopDetails() {
    _hideTimer?.cancel();

    setState(() {
      _showDetails = true;
    });

    if (_address.isEmpty && !_isLoadingAddress) {
      _loadAddress();
    }

    _hideTimer = Timer(const Duration(seconds: 7), () {
      if (mounted) {
        setState(() {
          _showDetails = false;
        });
      }
    });
  }

  Future<void> _loadAddress() async {
    final shopId = widget.shopId;
    if (shopId == null || shopId.trim().isEmpty) {
      setState(() => _address = 'Address not added');
      return;
    }

    setState(() => _isLoadingAddress = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .get();
      final data = snapshot.data() ?? <String, dynamic>{};

      final directAddress = _firstText(data, const [
        'fullAddress',
        'formattedAddress',
        'shopAddress',
        'address',
      ]);

      final address = directAddress.isNotEmpty
          ? directAddress
          : _buildAddressFromParts(data);

      if (mounted) {
        setState(() {
          _address = address.isEmpty ? 'Address not added' : address;
          _isLoadingAddress = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _address = 'Address not available';
          _isLoadingAddress = false;
        });
      }
    }
  }

  String _firstText(
      Map<String, dynamic> data,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return '';
  }

  String _buildAddressFromParts(Map<String, dynamic> data) {
    final parts = <String>[];

    void addPart(dynamic value) {
      if (value is! String) return;
      final text = value.trim();
      if (text.isNotEmpty && !parts.contains(text)) {
        parts.add(text);
      }
    }

    for (final sourceKey in const [
      'addressDetails',
      'address',
      'location',
    ]) {
      final nestedAddress = data[sourceKey];
      if (nestedAddress is Map) {
        for (final key in const [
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
          addPart(nestedAddress[key]);
        }
      }
    }

    for (final key in const [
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
      addPart(data[key]);
    }

    return parts.join(', ');
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _showShopDetails,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          Positioned(
            left: 12,
            right: 12,
            top: 14,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showDetails ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.72),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.shopName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: Colors.white70,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              _isLoadingAddress
                                  ? 'Loading address...'
                                  : (_address.isEmpty
                                  ? 'Address not added'
                                  : _address),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(color: Colors.white, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  static const Color _ink = Color(0xFF0F1D3A);
  static const Color _cyan = Color(0xFF38C7F3);
  static const Color _green = Color(0xFF27D65B);

  final controller = Get.find<ShopDashboardController>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Obx(() {
          if (controller.isLoading.value) return _buildShimmerUI(size);

          final shopData = controller.shop.value;
          if (shopData == null) {
            return const Center(child: Text("Shop not found"));
          }

          return RefreshIndicator(
            onRefresh: controller.refreshData,
            child: CustomScrollView(
              slivers: [
                // Main AppBar
                _buildSliverAppBar(context, size, shopData),

                // Selection Mode Toolbar - Pinned below AppBar when active
                Obx(
                      () =>
                  controller.isSelectionMode.value
                      ? _buildNewStickySectionHeader(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      color: AppColors.primary.withOpacity(0.1),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: controller.clearSelection,
                          ),
                          Text(
                            "${controller.selectedProductIds.length} selected",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.copy),
                            onPressed: controller.copySelected,
                            tooltip: "Copy",
                          ),
                          IconButton(
                            icon: const Icon(Icons.star),
                            onPressed:
                            controller.toggleSpecialForSelected,
                            tooltip: "Toggle Special",
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                            ),
                            onPressed: controller.deleteSelected,
                            tooltip: "Delete",
                          ),
                        ],
                      ),
                    ),
                  )
                      : const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),
                // === BANNERS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: "Banners",
                    actionLabel: "+ Add Banner",
                    onAction: () {
                      AddBannerBottomSheet.show(
                        context: context,
                        onSave: (_) async => controller.refreshData(),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildBannerSection(size),
                    ),
                  ),
                ),

                /// Dynamic Category Sections
                ..._buildCategorySlivers(size),

                // === SPECIAL PRODUCTS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: "Special Products",
                    actionLabel: "+ Add Product",
                    onAction: controller.openAddProduct,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildSpecialProductsSection(size),
                    ),
                  ),
                ),

                // === ALL PRODUCTS SECTION ===
                SliverToBoxAdapter(
                  child: _sectionWidget(
                    title: controller.allProductLimit > 0
                        ? "All Products (${controller.totalProducts.value}/${controller.allProductLimit})"
                        : "All Products",
                    actionLabel: "+ Add Product",
                    onAction: controller.openAddProduct,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildAllProductsSection(size),
                    ),
                  ),
                ),

                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _sectionWidget({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 3, 1, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: title,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context, Size size, ShopModel shop) {
    final topPadding = MediaQuery.paddingOf(context).top;
    const toolbarHeight = kToolbarHeight;
    final expandedHeight = (size.height * 0.48).clamp(390.0, 480.0).toDouble();

    return SliverAppBar(
      pinned: true,
      floating: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      expandedHeight: expandedHeight,
      leadingWidth: 58,
      backgroundColor: AppColors.success.withOpacity(0.5),
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.success.withOpacity(0.5),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          tooltip: 'Home',
          icon: Icon(
            Icons.home_rounded,
            color: Colors.blue.shade700,
            size: 20,
          ),
          onPressed: () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
        ),
      ),
      titleSpacing: 4,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _shopStatusAppBarControl(),
          const SizedBox(width: 5),
          _appBarButton(
            tooltip: 'Announcement',
            icon: Icons.campaign_outlined,
            onTap: () => ShopFollowerNotificationSheet.show(context),
          ),
          const SizedBox(width: 5),
          _appBarButton(
            tooltip: 'Insight',
            icon: Icons.insights_outlined,
            onTap: () => Get.to(ViewShopProfileScreen()),
          ),
        ],
      ),
      actions: [
        _appBarButton(
          tooltip: 'Product Enquiries',
          icon: Icons.chat_bubble_outline_rounded,
          onTap: () => Get.toNamed(AppRoutes.productEnquiriesScreen),
        ),
        const SizedBox(width: 8),
        _appBarButton(
          tooltip: 'More options',
          icon: Icons.more_vert_rounded,
          onTap: () => _showMenuPopup(context),
        ),
        const SizedBox(width: 10),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: _TimedShopInfoOverlay(
                shopName: shop.shopName ?? 'My Shop',
                shopId: ShopGlobal.instance.shopId,
                child: _shopPhoto(shop),
              ),
            ),
            Positioned.fill(
              top: topPadding + toolbarHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withOpacity(0.58),
                      ],
                      stops: const [0.0, 0.58, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: _shopContactDetails(shop),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopStatusAppBarControl() {
    return Obx(
          () => Container(
        width: 60,
        height: 36,
        padding: const EdgeInsets.only(left: 6, right: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                controller.isShopOpen.value ? 'OPEN' : 'CLOSED',
                maxLines: 1,
                style: TextStyle(
                  color: controller.isShopOpen.value
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(
              width: 27,
              height: 24,
              child: FittedBox(
                fit: BoxFit.contain,
                child: Switch(
                  value: controller.isShopOpen.value,
                  onChanged: controller.toggleShopOpen,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  activeColor: Colors.white,
                  activeTrackColor: _green,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: Colors.red.shade400,
                  trackOutlineColor:
                  const WidgetStatePropertyAll(Colors.transparent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appBarButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
      ),
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: Colors.blue.shade700, size: 19),
        onPressed: onTap,
      ),
    );
  }

  Widget _shopPhoto(ShopModel shop) {
    final imageUrl = shop.shopLogo ?? '';

    if (imageUrl.isEmpty) {
      return Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: Image.asset(
          'assets/img/logo.png',
          width: 86,
          opacity: const AlwaysStoppedAnimation(0.22),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _cyan),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: Icon(
          Icons.storefront_rounded,
          color: Colors.grey.shade500,
          size: 64,
        ),
      ),
    );
  }

  Widget _shopContactDetails(ShopModel shop) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _contactRow(
          icon: Icons.phone_outlined,
          value: shop.shopPhone?.trim().isNotEmpty == true
              ? shop.shopPhone!.trim()
              : 'Mobile number not added',
        ),
        const SizedBox(height: 5),
        _contactRow(
          icon: Icons.email_outlined,
          value: shop.email?.trim().isNotEmpty == true
              ? shop.email!.trim()
              : 'Email not added',
        ),
      ],
    );
  }

  Widget _contactRow({
    required IconData icon,
    required String value,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "No banners added yet",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.8,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                            'banners': FieldValue.arrayRemove([imageUrl]),
                          });

                          // 3. Update local state
                          controller.banners.removeWhere(
                                (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/img/logo.png", // Your app logo

                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.6),
                          ),
                        ),
                      ),
                      errorWidget:
                          (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.grey.shade600,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Failed to load",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts =
      controller.recentProducts
          .where((p) => (p.isSpecialItem == true) && (p.isDeleted != true))
          .toList();

      if (specialProducts.isEmpty) {
        return Container(
          height: 150, // Slightly taller for better empty state
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Center(
            child: Text(
              "No special products yet",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Filter out deleted products
      final activeProducts =
      controller.recentProducts.where((p) => p.isDeleted != true).toList();

      if (activeProducts.isEmpty) {
        return Column(
          children: [
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Center(
                child: Text(
                  "No products yet",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 05,
            crossAxisSpacing: 0,
            childAspectRatio: 0.55,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId =
        product.productId ?? ''; // Ensure product has unique ID

    return Obx(() {
      final isSelected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (LongPressStartDetails details) {
          // Capture the exact position of long press
          // THIS IS SAFE — globalPosition is always valid
          HapticFeedback.mediumImpact(); // Add this at the top
          final Offset tapPosition = details.globalPosition;

          // Only show context menu if NOT in selection mode
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(context, product, productId, tapPosition);
          } else {
            // If already in selection mode, just toggle selection
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
            isSelected
                ? Border.all(color: AppColors.primary, width: 0.5)
                : null,
            boxShadow:
            isSelected
                ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 2,
              ),
            ]
                : null,
          ),
          child: Card(
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Product Image Section
                  Expanded(
                    flex: 6,
                    child: Stack(
                      children: [
                        // Main Product Image
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: Container(
                            width: double.infinity,
                            color: Colors.white,
                            child: CachedNetworkImage(
                              imageUrl: product.mainImage ?? '',
                              fit: BoxFit.contain,
                              placeholder:
                                  (_, __) => Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                              errorWidget:
                                  (_, __, ___) => Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Special Item Badge
                        if (product.isSpecialItem == true)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amber.shade600,
                                    Colors.amber.shade400,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.4),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Stock Status Badge
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(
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
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 6,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Product Details Section
                  Expanded(
                    flex: 4,

                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightPrimary,
                        borderRadius: BorderRadius.only(
                          bottomRight: Radius.circular(10),
                          bottomLeft: Radius.circular(10),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Product Name
                            Flexible(
                              child: Center(
                                child: Text(
                                  product.productName ?? 'Unnamed Product',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),

                            SizedBox(height: 6),

                            // Price Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Selling Price
                                Flexible(
                                  child: Text(
                                    '₹${product.generalAttributes?['sellingPrice'] ?? '0'}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),

                                // View Details Icon
                                Container(
                                  padding: EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 10,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    });
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                color: Colors.white,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(size.width * 0.04),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(10),
                        bottomRight: Radius.circular(10),
                      ),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.wallet),
            title: const Text("Plans & Recharges"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(
                    () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
              );
            },
          ),
        ),

        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
      BuildContext context,
      dynamic product,
      String productId,
      Offset tapPosition, // The position where user long-pressed
      ) {
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                        "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
              currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
              currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                        "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                          currentSpecial
                              ? Colors.orange.shade700
                              : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                      (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                        "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                      (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),

        ///  Category implementation
        PopupMenuItem(
          padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products =
      controller.recentProducts
          .where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      )
          .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 400,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }


  List<Widget> _buildCategorySlivers(Size size) {
    final List<String> productCategories = [
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
      /// 🔍 Check if products exist for this category
      final products = controller.recentProducts.where(
            (p) =>
        (p.categories?.contains(category) ?? false) &&
            (p.isDeleted != true),
      );

      return products.isNotEmpty;
    })
        .map((category) {
      return SliverToBoxAdapter(
        child: _sectionWidget(
          title: category.capitalizeFirst ?? "",
          actionLabel: "+ Add Product",
          onAction: controller.openAddProduct,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildCategoryProductsSection(size, category),
          ),
        ),
      );
    })
        .toList();
  }
}*/

import 'dart:async';

import '../../../widgets/product_video_preview_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/shopkeeper/product_details_screen/product_details_screen.dart';
import 'package:shopfinder/app/modules/shopkeeper/view_shop_profile/ViewShopProfileScreen.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/shop_global.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/insight_gallery.dart';
import '../../../widgets/three_press_exit_scope.dart';
import '../../shop_recharge/recharge_page.dart';
import '../collections/widgets/collection_circle_item.dart';
import '../products_categories_update/product_category_vontroller.dart';
import '../widgets/add_banner_bottom_sheet.dart';
import '../shop_follower_notifications/shop_follower_notification_sheet.dart';
import 'shop_dashboard_controller.dart';

class _TimedShopInfoOverlay extends StatefulWidget {
  const _TimedShopInfoOverlay({
    super.key,
    required this.shopName,
    required this.shopId,
    required this.child,
  });

  final String shopName;
  final String? shopId;
  final Widget child;

  @override
  State<_TimedShopInfoOverlay> createState() =>
      _TimedShopInfoOverlayState();
}

class _TimedShopInfoOverlayState extends State<_TimedShopInfoOverlay> {
  Timer? _hideTimer;
  bool _showDetails = false;
  bool _isLoadingAddress = false;
  String _address = '';

  void _showShopDetails() {
    _hideTimer?.cancel();

    setState(() {
      _showDetails = true;
    });

    if (_address.isEmpty && !_isLoadingAddress) {
      _loadAddress();
    }

    _hideTimer = Timer(const Duration(seconds: 7), () {
      if (mounted) {
        setState(() {
          _showDetails = false;
        });
      }
    });
  }

  Future<void> _loadAddress() async {
    final shopId = widget.shopId;
    if (shopId == null || shopId.trim().isEmpty) {
      setState(() => _address = 'Address not added');
      return;
    }

    setState(() => _isLoadingAddress = true);

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('shops')
          .doc(shopId)
          .get();
      final data = snapshot.data() ?? <String, dynamic>{};

      final directAddress = _firstText(data, const [
        'fullAddress',
        'formattedAddress',
        'shopAddress',
        'address',
      ]);

      final address = directAddress.isNotEmpty
          ? directAddress
          : _buildAddressFromParts(data);

      if (mounted) {
        setState(() {
          _address = address.isEmpty ? 'Address not added' : address;
          _isLoadingAddress = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _address = 'Address not available';
          _isLoadingAddress = false;
        });
      }
    }
  }

  String _firstText(
      Map<String, dynamic> data,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return '';
  }

  String _buildAddressFromParts(Map<String, dynamic> data) {
    final parts = <String>[];

    void addPart(dynamic value) {
      if (value is! String) return;
      final text = value.trim();
      if (text.isNotEmpty && !parts.contains(text)) {
        parts.add(text);
      }
    }

    for (final sourceKey in const [
      'addressDetails',
      'address',
      'location',
    ]) {
      final nestedAddress = data[sourceKey];
      if (nestedAddress is Map) {
        for (final key in const [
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
          addPart(nestedAddress[key]);
        }
      }
    }

    for (final key in const [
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
      addPart(data[key]);
    }

    return parts.join(', ');
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _showShopDetails,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showDetails ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.72),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(10),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.shopName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: Colors.white70,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              _isLoadingAddress
                                  ? 'Loading address...'
                                  : (_address.isEmpty
                                  ? 'Address not added'
                                  : _address),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minHeight;
  final double maxHeight;
  final Widget widget;

  _StickyHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.widget,
  });

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return Container(color: Colors.white, child: widget);
  }

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight ||
        oldDelegate.widget != widget;
  }
}

class ShopDashboardScreen extends StatelessWidget {
  static const Color _ink = Color(0xFF0F1D3A);
  static const Color _cyan = Color(0xFF38C7F3);
  static const Color _green = Color(0xFF27D65B);

  final controller = Get.find<ShopDashboardController>();
  final GlobalKey<_TimedShopInfoOverlayState> _shopInfoOverlayKey =
  GlobalKey<_TimedShopInfoOverlayState>();

  ShopDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final topPadding = MediaQuery.paddingOf(context).top;
    final photoAreaHeight =
    (size.height * 0.48).clamp(390.0, 480.0).toDouble();
    final fixedPhotoHeight =
        photoAreaHeight - topPadding - kToolbarHeight;

    return ThreePressExitScope(
      child: Container(
        decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Obx(() {
            if (controller.isLoading.value) return _buildShimmerUI(size);

            final shopData = controller.shop.value;
            if (shopData == null) {
              return const Center(child: Text("Shop not found"));
            }

            return Stack(
              children: [
                Positioned(
                  top: topPadding + kToolbarHeight,
                  left: 0,
                  right: 0,
                  height: fixedPhotoHeight,
                  child: RepaintBoundary(
                    child: _buildFixedShopPhoto(shopData),
                  ),
                ),
                RefreshIndicator(
                  onRefresh: controller.refreshData,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                    //  parent: BouncingScrollPhysics(),
                      parent: ClampingScrollPhysics(),
                    ),
                    slivers: [
                      // Solid, pinned app bar. The photo is not inside it.
                      _buildSliverAppBar(context),

                      // Transparent space reveals the fixed photo underneath.
                      SliverToBoxAdapter(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _shopInfoOverlayKey.currentState
                              ?._showShopDetails(),
                          child: SizedBox(height: fixedPhotoHeight),
                        ),
                      ),

                      // Selection Mode Toolbar - Pinned below AppBar when active
                      Obx(
                            () =>
                        controller.isSelectionMode.value
                            ? _buildNewStickySectionHeader(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            color: AppColors.primary.withOpacity(0.1),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: controller.clearSelection,
                                ),
                                Text(
                                  "${controller.selectedProductIds.length} selected",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.copy),
                                  onPressed: controller.copySelected,
                                  tooltip: "Copy",
                                ),
                                IconButton(
                                  icon: const Icon(Icons.star),
                                  onPressed:
                                  controller.toggleSpecialForSelected,
                                  tooltip: "Toggle Special",
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: controller.deleteSelected,
                                  tooltip: "Delete",
                                ),
                              ],
                            ),
                          ),
                        )
                            : const SliverToBoxAdapter(child: SizedBox.shrink()),
                      ),
                      // === BANNERS SECTION ===
                      SliverToBoxAdapter(
                        child: _sectionWidget(
                          title: "Banners",
                          actionLabel: "+ Add Banner",
                          onAction: () {
                            AddBannerBottomSheet.show(
                              context: context,
                              onSave: (_) async => controller.refreshData(),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildBannerSection(size),
                          ),
                        ),
                      ),


                      // === INSIGHTS SECTION ===
                      SliverToBoxAdapter(
                        child: _sectionWidget(
                          title: "Insights",
                          actionLabel: "Manage Insights",
                          onAction: () async {
                            await Get.toNamed(AppRoutes.shopInsight);
                            await controller.refreshData();
                          },
                          child: shopData.visibleInsightImages.isEmpty
                              ? Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Text(
                                'Add interior, ambience, room, facility, or storefront photos. Your package controls how many Insight photos you can publish.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                          )
                              : InsightGalleryStrip(
                            images: shopData.visibleInsightImages,
                            showTitle: false,
                            height: 145,
                            itemWidth: 210,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                      ),

                      /// Dynamic Category Sections
                      ..._buildCategorySlivers(size),

                      // === SPECIAL PRODUCTS SECTION ===
                      /*SliverToBoxAdapter(
                        child: _sectionWidget(
                          title: "Special Products",
                          actionLabel: "+ Add Product",
                          onAction: controller.openAddProduct,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildSpecialProductsSection(size),
                          ),
                        ),
                      ),*/

                      // === PRODUCTS + COLLECTION NAVIGATOR ===
                      // The collection container replaces the old "All Products"
                      // heading. There is only one virtual All at the root level.
                      SliverToBoxAdapter(
                        child: _buildDashboardProductsCollectionSection(
                          context,
                          size,
                        ),
                      ),

                      // Bottom padding
                      const SliverToBoxAdapter(child: SizedBox(height: 80)),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildDashboardProductsCollectionSection(
      BuildContext context,
      Size size,
      ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 3, 1, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDashboardCollectionNavigator(context),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildAllProductsSection(size),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardCollectionNavigator(BuildContext context) {
    return Obx(() {
      final roots = controller.rootCollections;
      final root = controller.selectedRootCollection;
      final subs = controller.selectedSubCollections;
      final sub = controller.selectedSubCollection;
      final thirds = controller.selectedThirdCollections;

      return Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Collections',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  '${controller.totalProducts.value}/${controller.allProductLimit}'
                  '${controller.isFreeProductPlan ? ' free' : ''}',
                  style: TextStyle(
                    color: controller.canAddProduct ? Colors.teal.shade700 : Colors.red.shade700,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: controller.openAddProduct,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('+ Add Product'),
                ),
                IconButton(
                  onPressed: () => Get.toNamed(AppRoutes.collectionManagement),
                  icon: const Icon(Icons.settings_outlined, size: 19),
                  tooltip: 'Manage collections',
                  visualDensity: VisualDensity.compact,
                  color: AppColors.primary,
                ),
              ],
            ),
            _dashboardCollectionStrip(
              items: roots,
              selectedId: controller.selectedCollectionId.value,
              size: 54,
              includeAll: true,
              onAll: () => controller.selectDashboardCollection(null),
              onSelect: controller.selectDashboardCollection,
            ),
            if (root != null) ...[
              _dashboardCollectionStrip(
                items: subs,
                selectedId: controller.selectedSubCollectionId.value,
                size: 48,
                onSelect: controller.selectDashboardSubCollection,
              ),
            ],
            if (sub != null) ...[
              _dashboardCollectionStrip(
                items: thirds,
                selectedId: controller.selectedThirdCollectionId.value,
                size: 44,
                onSelect: controller.selectDashboardThirdCollection,
              ),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.filter_alt_outlined,
                  size: 15,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    controller.selectedCollectionId.value.isEmpty
                        ? 'All shop products. Create only the collections your shop needs.'
                        : 'Filtering dashboard: ${controller.selectedCollectionLabel}. Add Product goes here automatically.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _dashboardCollectionStrip({
    required List<dynamic> items,
    required String selectedId,
    required double size,
    required ValueChanged<String?> onSelect,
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

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Widget _sectionWidget({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(1, 3, 1, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionHeader(
            title: title,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildNewStickySectionHeader({required Widget child}) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _StickyHeaderDelegate(
        minHeight: 50,
        maxHeight: 50,
        widget: child,
      ),
    );
  }

  Widget _buildFixedShopPhoto(ShopModel shop) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _TimedShopInfoOverlay(
          key: _shopInfoOverlayKey,
          shopName: shop.shopName ?? 'My Shop',
          shopId: ShopGlobal.instance.shopId,
          child: _shopPhoto(shop),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withOpacity(0.58),
                ],
                stops: const [0.0, 0.58, 1.0],
              ),
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: _shopContactDetails(shop),
        ),
      ],
    );
  }

  ///---------------------------------------AppBar-----------------------------------------------------------------

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      floating: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: kToolbarHeight,
      leadingWidth: 58,
      backgroundColor: AppColors.success,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: AppColors.success,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          tooltip: 'Home',
          icon: Icon(
            Icons.home_rounded,
            color: Colors.blue.shade700,
            size: 20,
          ),
          onPressed: () => Get.offAndToNamed(AppRoutes.userBottomNavBar),
        ),
      ),
      titleSpacing: 4,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _shopStatusAppBarControl(),
          const SizedBox(width: 5),
          _appBarButton(
            tooltip: 'Announcement',
            icon: Icons.campaign_outlined,
            onTap: () => ShopFollowerNotificationSheet.show(context),
          ),
          const SizedBox(width: 5),

          /* IconButton(
            tooltip: 'Order requests',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Get.toNamed(AppRoutes.orderRequestsScreen),
          ),*/
          _appBarButton(
            tooltip: 'Product Enquiries',
            icon: Icons.chat_bubble_outline_rounded,
             onTap: () => Get.toNamed(AppRoutes.productEnquiriesScreen),
            /* onTap: () {
              Get.snackbar(
                'Coming Soon',
                'Enquiries will be available soon',
                snackPosition: SnackPosition.TOP,
                backgroundColor: Colors.white,
                colorText: Colors.black87,
                margin: const EdgeInsets.all(12),
                borderRadius: 12,
                duration: const Duration(seconds: 2),*/
            /*onTap:  () {
              TopSnack.show(
                context,
                title: 'Coming Soon',
                message: 'Product Enquiries will be available soon',
              );
            },*/
          ),
          const SizedBox(width: 5),
          _appBarButton(
            tooltip: 'Order requests',
            icon: Icons.receipt_long_outlined,
            // onTap: () => Get.toNamed(AppRoutes.orderRequestsScreen),
            onTap:  () {
              TopSnack.show(
                context,
                title: 'Coming Soon',
                message: 'ProductOrders will be available soon',
              );
            },
          ),
        ],
      ),
      actions: [

        const SizedBox(width: 8),
      /*  Obx(() => _ActivationGuidePulse(
          active: controller.activationGuideStep.value == 1,
          label: 'Tap here',
          child: _appBarButton(
            tooltip: 'More options',
            icon: Icons.more_vert_rounded,
            onTap: () {
              controller.activationMenuOpened();
              _showMenuPopup(context);
            },
          ),
        )),*/

       /* Obx(() {
          final showArrow = controller.activationGuideStep.value == 1;

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showArrow)
                const _BlinkingMenuArrow(),

              IconButton(
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.black87,
                ),
                onPressed: () {
                  controller.activationMenuOpened();
                  _showMenuPopup(context);
                },
              ),
            ],
          );
        }),*/

        _appBarButton(
          tooltip: 'More options',
          icon: Icons.more_horiz_rounded,
          onTap: () {
            controller.activationMenuOpened();
            _showMenuPopup(context);
          },
        ),


        const SizedBox(width: 10),
      ],
    );
  }


  Widget _shopStatusAppBarControl() {
    return Obx(
          () => Container(
        width: 60,
        height: 36,
        padding: const EdgeInsets.only(left: 6, right: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                controller.isShopOpen.value ? 'OPEN' : 'CLOSED',
                maxLines: 1,
                style: TextStyle(
                  color: controller.isShopOpen.value
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(
              width: 27,
              height: 24,
              child: FittedBox(
                fit: BoxFit.contain,
                child: Switch(
                  value: controller.isShopOpen.value,
                  onChanged: controller.toggleShopOpen,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  activeColor: Colors.white,
                  activeTrackColor: _green,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: Colors.red.shade400,
                  trackOutlineColor:
                  const WidgetStatePropertyAll(Colors.transparent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appBarButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
      ),
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        icon: Icon(icon, color: Colors.blue.shade700, size: 19),
        onPressed: onTap,
      ),
    );
  }

  Widget _shopPhoto(ShopModel shop) {
    final imageUrl = shop.shopLogo ?? '';

    if (imageUrl.isEmpty) {
      return Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: Image.asset(
          'assets/img/logo.png',
          width: 86,
          opacity: const AlwaysStoppedAnimation(0.22),
        ),
      );
    }

    return Image.network(
      imageUrl.trim(),
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      fit: BoxFit.cover,
      frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _cyan),
      ),
      errorBuilder: (_, __, ___) => Container(
        color: Colors.grey.shade100,
        alignment: Alignment.center,
        child: Icon(
          Icons.storefront_rounded,
          color: Colors.grey.shade500,
          size: 64,
        ),
      ),
    );
  }

  Widget _shopContactDetails(ShopModel shop) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _contactRow(
          icon: Icons.phone_outlined,
          value: shop.shopPhone?.trim().isNotEmpty == true
              ? shop.shopPhone!.trim()
              : 'Mobile number not added',
        ),
        const SizedBox(height: 5),
        _contactRow(
          icon: Icons.email_outlined,
          value: shop.email?.trim().isNotEmpty == true
              ? shop.email!.trim()
              : 'Email not added',
        ),
      ],
    );
  }

  Widget _contactRow({
    required IconData icon,
    required String value,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBannerSection(Size size) {
    return Obx(() {
      if (controller.banners.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "No banners added yet",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: controller.banners.length,
            itemBuilder: (ctx, index) {
              final String imageUrl =
                  controller.banners[index]['imageUrl'] ?? '';

              return Container(
                width: size.width * 0.8,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GestureDetector(
                    onLongPress: () async {
                      final confirm = await Get.dialog<bool>(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: const Text("Delete Banner?"),
                          content: const Text(
                            "This banner will be permanently removed.",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(result: false),
                              child: const Text("Cancel"),
                            ),
                            TextButton(
                              onPressed: () => Get.back(result: true),
                              child: const Text(
                                "Delete",
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // 1. Delete from Firebase Storage
                          await StorageService.deleteShopBanner(imageUrl);

                          // 2. Remove from Firestore shop document
                          await FirebaseFirestore.instance
                              .collection('shops')
                              .doc(ShopGlobal.instance.shopId)
                              .update({
                            'banners': FieldValue.arrayRemove([imageUrl]),
                          });

                          // 3. Update local state
                          controller.banners.removeWhere(
                                (b) => b['imageUrl'] == imageUrl,
                          );
                          ShopGlobal.instance.removeBanner(imageUrl);

                          Get.snackbar(
                            "Deleted",
                            "Banner removed successfully",
                            backgroundColor: Colors.red.shade600,
                            colorText: Colors.white,
                            duration: const Duration(seconds: 3),
                            snackPosition: SnackPosition.BOTTOM,
                          );
                        } catch (e) {
                          Get.snackbar(
                            "Error",
                            "Failed to delete banner",
                            backgroundColor: Colors.red,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                    child: Image.network(
                      imageUrl.trim(),
                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                      fit: BoxFit.cover,
                      frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/img/logo.png", // Your app logo

                            fit: BoxFit.cover,
                            opacity: const AlwaysStoppedAnimation(0.6),
                          ),
                        ),
                      ),
                      errorBuilder:
                          (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: Colors.grey.shade600,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Failed to load",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildSpecialProductsSection(Size size) {
    return Obx(() {
      final specialProducts = controller
          .filterBySelectedCollection(controller.recentProducts)
          .where((p) => p.isSpecialItem == true)
          .toList();

      if (specialProducts.isEmpty) {
        return Container(
          height: 150, // Slightly taller for better empty state
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Center(
            child: Text(
              "No special products yet",
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 200, // Fixed height to fit 2 rows comfortably
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            // Smooth iOS-like bounce
            padding: const EdgeInsets.symmetric(horizontal: 8),
            // Nice side padding
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1, // Fixed 2 rows (top + bottom)
              mainAxisSpacing: 12, // Vertical gap between rows
              crossAxisSpacing: 12, // Horizontal gap between columns
              childAspectRatio: 1.5, // Keeps cards tall and proportional
            ),
            itemCount: specialProducts.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(specialProducts[index], size, ctx);
            },
          ),
        ),
      );
    });
  }

  ///  All Products Section  ---------------------------------------------------------------------
  Widget _buildAllProductsSection(Size size) {
    return Obx(() {
      // Apply the collection navigator selection as well as deleted-product filtering.
      final activeProducts =
      controller.filterBySelectedCollection(controller.recentProducts);

      if (activeProducts.isEmpty) {
        return Column(
          children: [
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Center(
                child: Text(
                  "No products yet",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 40),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 05,
            crossAxisSpacing: 0,
            childAspectRatio: 0.55,
          ),
          itemCount: activeProducts.length,
          itemBuilder: (ctx, index) {
            return _buildProductCard(activeProducts[index], size, ctx);
          },
        ),
      );
    });
  }

  /// Product Card Design  ----------------------------------------------------------------

  Widget _buildProductCard(dynamic product, Size size, BuildContext context) {
    final String productId =
        product.productId ?? ''; // Ensure product has unique ID

    return Obx(() {
      final isSelected = controller.selectedProductIds.contains(productId);

      return GestureDetector(
        onTap: () {
          if (controller.isSelectionMode.value) {
            controller.toggleSelection(productId);
          } else {
            Get.to(() => ProductDetailsScreen(product: product));
          }
        },
        onLongPressStart: (LongPressStartDetails details) {
          // Capture the exact position of long press
          // THIS IS SAFE — globalPosition is always valid
          HapticFeedback.mediumImpact(); // Add this at the top
          final Offset tapPosition = details.globalPosition;

          // Only show context menu if NOT in selection mode
          if (!controller.isSelectionMode.value) {
            _showProductContextMenu(context, product, productId, tapPosition);
          } else {
            // If already in selection mode, just toggle selection
            controller.toggleSelection(productId);
          }
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
            isSelected
                ? Border.all(color: AppColors.primary, width: 0.5)
                : null,
            boxShadow:
            isSelected
                ? [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 2,
              ),
            ]
                : null,
          ),
          child: Card(
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Product Image Section
                  Expanded(
                    flex: 6,
                    child: Stack(
                      children: [
                        // Main Product Image
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: Container(
                            width: double.infinity,
                            color: Colors.white,
                            child: Image.network(
                              (product.mainImage ?? '').trim(),
                              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                              fit: BoxFit.contain,
                              frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                              errorBuilder:
                                  (_, __, ___) => Container(
                                color: Colors.grey.shade100,
                                child: Center(
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.grey.shade400,
                                    size: 32,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Special Item Badge
                        if (product.isSpecialItem == true)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amber.shade600,
                                    Colors.amber.shade400,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withOpacity(0.4),
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Stock Status Badge
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(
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
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              product.generalAttributes?['inStock'] == true
                                  ? 'In Stock'
                                  : 'Out',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 6,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                        if (!controller.isSelectionMode.value && product.hasVideo)
                          Positioned(
                            bottom: 6,
                            right: 6,
                            child: ProductVideoPreviewButton(product: product),
                          ),
                      ],
                    ),
                  ),

                  // Product Details Section
                  Expanded(
                    flex: 4,

                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.lightPrimary,
                        borderRadius: BorderRadius.only(
                          bottomRight: Radius.circular(10),
                          bottomLeft: Radius.circular(10),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Product Name
                            Flexible(
                              child: Center(
                                child: Text(
                                  product.productName ?? 'Unnamed Product',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                    height: 1.3,
                                  ),
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),

                            if (product.description != null) ...[
                              SizedBox(height: 3),
                              Text(
                                product.description!,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                            SizedBox(height: 6),

                            // Price Section
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Selling Price
                                Flexible(
                                  child: Text(
                                    '₹${product.generalAttributes?['sellingPrice'] ?? '0'}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),

                                // View Details Icon
                                Container(
                                  padding: EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 10,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    });
  }

  Widget _buildShimmerUI(Size size) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                color: Colors.white,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(size.width * 0.04),
              child: Column(
                children: [
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(10),
                        bottomRight: Radius.circular(10),
                      ),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 20),
                  Container(
                    height: 400,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenuPopup(BuildContext context) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(Get.width, 0, 0, 0),
      items: [
        PopupMenuItem(
         /* child: Obx(() => _ActivationGuidePulse(
            active: controller.activationGuideStep.value == 2,
            label: 'Tap here',
            expand: true,
            child: ListTile(
              leading: const Icon(Icons.wallet),
              title: const Text("Plans & Recharges"),
              onTap: () {
                controller.finishActivationGuide();
                Navigator.of(context).pop();
                Get.to(
                      () => PackageSelectionPage(shopId: UserGlobal.instance.shopId!),
                );
              },
            ),
          )),*/
          child: Obx(() => ListTile(
            leading: const Icon(Icons.wallet),
            title: Row(
              children: [
                if (controller.activationGuideStep.value == 2) ...[
                  const _BlinkingMenuArrow(),
                  const SizedBox(width: 8),
                ],
                const Expanded(
                  child: Text("Plans & Recharges"),
                ),
              ],
            ),
            onTap: () {
              controller.finishActivationGuide();
              Navigator.of(context).pop();
              Get.to(
                    () => PackageSelectionPage(
                  shopId: UserGlobal.instance.shopId!,
                ),
              );
            },
          )),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.store_outlined),
            title: const Text("Shop Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.to(ViewShopProfileScreen());
            },
          ),
        ),
        /* PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.person_2_outlined),
            title: const Text("User Profile"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.userProfileScreen);
            },
          ),
        ),*/


        /* PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text("Notify Followers"),
            subtitle: const Text("Uses your package notification allowance"),
            onTap: () {
              Navigator.of(context).pop();
              ShopFollowerNotificationSheet.show(context);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.account_tree_outlined),
            title: const Text("Collections"),
            subtitle: const Text("Men, Women, Kids → Shirts, Pants, etc."),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.collectionManagement);
            },
          ),
        ),*/
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text("Settings"),
            onTap: () {
              Navigator.of(context).pop();
              Get.toNamed(AppRoutes.shopSettings);
            },
          ),
        ),
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () {
              Navigator.of(context).pop();

              controller.logout(context);
            },
          ),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    );
  }

  /// ------ Options provided on long press Product --------------------------------
  void _showProductContextMenu(
      BuildContext context,
      dynamic product,
      String productId,
      Offset tapPosition, // The position where user long-pressed
      ) {
    final RenderBox overlay =
    Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,

      position: RelativeRect.fromRect(
        Rect.fromCenter(center: tapPosition, width: 0, height: 0),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: [
        ///Add to collection
        PopupMenuItem(
          child: ListTile(
            leading: const Icon(
              Icons.create_new_folder_outlined,
              color: AppColors.primary,
            ),
            title: const Text("Add to collection"),
            onTap: () {
              Navigator.of(context).pop();
              _showDashboardAssignCollectionSheet(
                context,
                product as ProductModel,
              );
            },
          ),
        ),
        ///  Category implementation
        PopupMenuItem(
          // padding: EdgeInsets.zero,
          child: Builder(
            builder: (context) {
              final controller2 = Get.put(ShopProductController());
              final dashboardController = Get.find<ShopDashboardController>();

              return Obx(() {
                final shop = dashboardController.shop.value;

                if (shop == null) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text("Loading..."),
                  );
                }

                final List<Map<String, String>> categories = [
                  {"key": "newInArea", "label": "Newly Known"},
                  //  "newInArea","premium","recommended","trending"
                  {"key": "premium", "label": "Premium"},
                  {"key": "recommended", "label": "Recommended"},
                  {"key": "trending", "label": "Trending"},
                ];

                return PopupMenuButton<String>(
                  offset: const Offset(150, 0),

                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Row(
                        children: [
                          Icon(Icons.list),
                          SizedBox(width: 10),
                          Text("Add to"),
                        ],
                      ),
                      Icon(Icons.arrow_right),
                    ],
                  ),

                  onSelected: (value) async {
                    if (controller2.isAssigning.value) return;

                    final shopId = UserGlobal.instance.shopId;
                    if (shopId == null) return;

                    await controller2.assignCategory(
                      shopId: shopId,
                      productId: productId,
                      categoryName: value,
                    );
                  },

                  itemBuilder: (context) {
                    return categories.map((cat) {
                      final key = cat["key"] ?? "";
                      final label = cat["label"] ?? "";

                      final used = shop.categoryUsage[key] ?? 0;
                      final limit = shop.categoryLimits[key] ?? 0;

                      final isDisabled = (limit > 0) && (used >= limit);

                      return PopupMenuItem<String>(
                        value: key,
                        enabled: !isDisabled && !controller2.isAssigning.value,

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                color: isDisabled ? Colors.grey : Colors.black,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  "$used/$limit",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    isDisabled ? Colors.grey : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (controller2.isAssigning.value)
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList();
                  },
                );
              });
            },
          ),
        ),
        ///Select multiple
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.check_circle_outline),
            title: Text("Select Multiple"),
            onTap: () {
              Navigator.of(context).pop();
              controller.isSelectionMode.value = true;
              controller.toggleSelection(productId);
            },
          ),
        ),
        ///Copy item
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.copy),
            title: Text("Copy Item"),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final String productName = product.productName ?? 'this product';

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: const Text(
                    "Copy Product?",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    "Create a duplicate of \"$productName\"?\n"
                        "A new product with the same details will be added.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: const Text(
                        "Copy",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, stop here
              if (confirm != true) return;

              try {
                // Copy the product using your reusable FirestoreService method
                final ProductModel copiedProduct = await controller
                    .firestoreService
                    .copyProduct(product);

                // Add the new copied product to the local list
                controller.recentProducts.add(copiedProduct);
                controller.recentProducts.refresh();

                Get.snackbar(
                  "Success",
                  "\"$productName\" has been duplicated",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 3),
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to copy product",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),
        ///Delet
        PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.delete_outline, color: Colors.red),
            title: Text("Delete", style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.of(context).pop();
              final confirm = await Get.dialog<bool>(
                AlertDialog(
                  title: Text("Delete Products?"),
                  content: Text(
                    "Permanently delete \"${product.productName ?? 'this product'}\"?\n"
                        "This action cannot be undone.",
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        "Delete",
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await controller.firestoreService.softDeleteProduct(productId);
                controller.recentProducts.removeWhere(
                      (p) => p.productId == productId,
                );
                Get.snackbar("Deleted", "Product removed");
              }
            },
          ),
        ),
        ///MArk as special
       /* PopupMenuItem(
          child: ListTile(
            leading: Icon(Icons.star_border),
            title: Text(
              product.isSpecialItem == true
                  ? "Remove from Special"
                  : "Mark as Special",
            ),
            onTap: () async {
              Navigator.of(context).pop(); // Close the context menu first

              final bool currentSpecial = product.isSpecialItem ?? false;
              final String actionText =
              currentSpecial ? "Remove from Special" : "Mark as Special";
              final String confirmButtonText =
              currentSpecial ? "Remove" : "Mark Special";

              final bool? confirm = await Get.dialog<bool>(
                AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    "$actionText?",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(
                    currentSpecial
                        ? "Remove \"${product.productName ?? 'this product'}\" from special items?"
                        : "Mark \"${product.productName ?? 'this product'}\" as a special item?\n"
                        "It will be highlighted in the Special Products section.",
                    style: const TextStyle(color: Colors.grey),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(result: false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        confirmButtonText,
                        style: TextStyle(
                          color:
                          currentSpecial
                              ? Colors.orange.shade700
                              : Colors.amber.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              // If user cancelled, do nothing
              if (confirm != true) return;

              try {
                // Toggle in Firestore
                await controller.firestoreService.toggleProductSpecial(
                  productId,
                  currentSpecial,
                );

                // Update local product using copyWith
                final int index = controller.recentProducts.indexWhere(
                      (p) => p.productId == productId,
                );
                if (index != -1) {
                  controller.recentProducts[index] = controller
                      .recentProducts[index]
                      .copyWith(isSpecialItem: !currentSpecial);
                  controller.recentProducts.refresh();
                }

                Get.snackbar(
                  "Success",
                  currentSpecial
                      ? "Removed from Special items"
                      : "Marked as Special item",
                  backgroundColor: AppColors.success,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              } catch (e) {
                Get.snackbar(
                  "Error",
                  "Failed to update special status",
                  backgroundColor: AppColors.error,
                  colorText: Colors.white,
                );
              }
            },
          ),
        ),*/




      ],
    );
  }

  Future<void> _showDashboardAssignCollectionSheet(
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
            if (!subs.any((item) => item.collectionId == subId)) {
              subId = '';
              thirdId = '';
            }

            final thirds = subId.isEmpty
                ? <dynamic>[]
                : controller.shopCollections
                .where((item) => item.parentCollectionId == subId)
                .toList();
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
                    const SizedBox(height: 6),
                    Text(
                      'Choose the collection path. Use the main All option only when the product should have no collection.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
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
                        ...roots.map(
                              (item) => DropdownMenuItem(
                            value: item.collectionId,
                            child: Text(item.name),
                          ),
                        ),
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
                          ...subs.map(
                                (item) => DropdownMenuItem(
                              value: item.collectionId,
                              child: Text(item.name),
                            ),
                          ),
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
                          ...thirds.map(
                                (item) => DropdownMenuItem(
                              value: item.collectionId,
                              child: Text(item.name),
                            ),
                          ),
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

  Widget _buildCategoryProductsSection(Size size, String category) {
    return Obx(() {
      final products = controller
          .filterBySelectedCollection(controller.recentProducts)
          .where((p) => p.categories?.contains(category) ?? false)
          .toList();

      /// ❌ Do not show empty categories
      if (products.isEmpty) {
        return const SizedBox();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0),
        child: SizedBox(
          height: 200,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: products.length,
            itemBuilder: (ctx, index) {
              return _buildProductCard(products[index], size, ctx);
            },
          ),
        ),
      );
    });
  }


  List<Widget> _buildCategorySlivers(Size size) {
    final List<String> productCategories = [
      "newInArea",
      "premium",
      "recommended",
      "trending",
    ];

    return productCategories
        .where((category) {
      /// 🔍 Check if products exist for this category
      final products = controller
          .filterBySelectedCollection(controller.recentProducts)
          .where((p) => p.categories?.contains(category) ?? false);

      return products.isNotEmpty;
    })
        .map((category) {
      return SliverToBoxAdapter(
        child: _sectionWidget(
          title: category.capitalizeFirst ?? "",
          actionLabel: "+ Add Product",
          onAction: controller.openAddProduct,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildCategoryProductsSection(size, category),
          ),
        ),
      );
    })
        .toList();
  }
}
void _showComingSoonSnackBar(
    BuildContext context,
    String message,
    ) {
  final messenger = ScaffoldMessenger.of(context);

  messenger.hideCurrentSnackBar();

  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),

      backgroundColor: Colors.black87,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.all(12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}

class TopSnack {
  static OverlayEntry? _entry;

  static void show(
      BuildContext context, {
        required String title,
        required String message,
      }) {
    // Remove previous snackbar if still visible
    _entry?.remove();
    _entry = null;

    final overlay = Overlay.of(
      context,
      rootOverlay: true,
    );

    _entry = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: MediaQuery.of(context).padding.top+ kToolbarHeight + 10,
          left: 12,
          right: 12,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          message,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_entry!);

    Future.delayed(const Duration(seconds: 3), () {
      _entry?.remove();
      _entry = null;
    });
  }
}

class _ActivationGuidePulse extends StatefulWidget {
  const _ActivationGuidePulse({
    required this.active,
    required this.label,
    required this.child,
    this.expand = false,
  });

  final bool active;
  final String label;
  final Widget child;
  final bool expand;

  @override
  State<_ActivationGuidePulse> createState() =>
      _ActivationGuidePulseState();
}
class _ActivationGuidePulseState extends State<_ActivationGuidePulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _pulse = Tween<double>(begin: 0.25, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.active) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _ActivationGuidePulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Container(
        width: widget.expand ? double.infinity : null,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primary.withOpacity(_pulse.value),
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(_pulse.value * 0.35),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            widget.child,
            Positioned(
              right: widget.expand ? 10 : -4,
              top: widget.expand ? -8 : 34,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    widget.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _BlinkingMenuArrow extends StatefulWidget {
  const _BlinkingMenuArrow();

  @override
  State<_BlinkingMenuArrow> createState() => _BlinkingMenuArrowState();
}

class _BlinkingMenuArrowState extends State<_BlinkingMenuArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animationController,
      child: const Icon(
        Icons.arrow_forward_rounded,
        color: Colors.deepOrange,
        size: 28,
      ),
    );
  }
}