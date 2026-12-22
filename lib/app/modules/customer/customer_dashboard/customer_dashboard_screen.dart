import 'lazy_shop_feed.dart';
import 'home_reads.dart';
import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'dart:async';
import 'dart:math' as math;


import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/widgets/shopcard.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../../widgets/project_images.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../routes/app_routes.dart';
import 'customer_dashboard_controller.dart';



class CustomerDashboardScreen extends StatelessWidget {
  const CustomerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CustomerDashboardController>();

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.success,//.withOpacity(0.5),
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(
                Icons.location_on,
                color: Colors.blue.shade700,
                size: 20,
              ),
              onPressed: controller.chooseLocation,
            ),
          ),
         title: Obx(() {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _GreetingCuboid(
                  key: ValueKey<int>(
                    controller.greetingAnimationCycle.value,
                  ),
                  greetingText: controller.activeGreeting.value,
                  defaultText:
                  UserGlobal.instance.fullName?.trim().isNotEmpty == true
                      ? UserGlobal.instance.fullName!.trim()
                      : 'Guest',
                  startOnDefaultFace:
                  controller.greetingAnimationCompleted.value,
                  startAnimation: true,
                  onAnimationCompleted:
                  controller.completeGreetingAnimation,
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
            );
          }),
      /*  title: Obx(() {
            final String userName =
            UserGlobal.instance.fullName?.trim().isNotEmpty == true
                ? UserGlobal.instance.fullName!.trim()
                : 'Guest';

            final String location =
                Get.find<GlobalLocationService>().displayLocation.value;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: controller.chooseLocation,
              child: _GreetingCuboid(
                key: ValueKey<int>(
                  controller.greetingAnimationCycle.value,
                ),
                greetingText: controller.activeGreeting.value,

                // Username and location shown after rotation
                defaultChild: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 11,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white70,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 8,
                          color: Colors.white70,
                        ),
                      ],
                    ),
                  ],
                ),

                startOnDefaultFace:
                controller.greetingAnimationCompleted.value,
                startAnimation: true,
                onAnimationCompleted:
                controller.completeGreetingAnimation,
              ),
            );
          }),  */
         /* title: Obx(() {
          final String userName =
          UserGlobal.instance.fullName?.trim().isNotEmpty == true
              ? UserGlobal.instance.fullName!.trim()
              : 'Guest';

          final String location =
              Get.find<GlobalLocationService>().displayLocation.value;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: controller.chooseLocation,
            child: _GreetingCuboid(
              key: ValueKey<int>(
                controller.greetingAnimationCycle.value,
              ),
              greetingText: controller.activeGreeting.value,
              userName: userName,
              locationText: location,
              startOnDefaultFace:
              controller.greetingAnimationCompleted.value,
              startAnimation: true,
              onAnimationCompleted:
              controller.completeGreetingAnimation,
            ),
          );

        }),*/
          actions: [
            // Manual refresh for users who change their position.
          /*Obx(
                  () => Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  tooltip: 'Refresh nearby shops',
                  onPressed:
                  controller.isShopsLoading.value ||
                      controller.showFetchingShopsIndicator.value
                      ? null
                      : controller.refreshDashboard,
                  icon:
                  controller.isShopsLoading.value ||
                      controller.showFetchingShopsIndicator.value
                      ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.blue.shade700,
                    ),
                  )
                      : Icon(
                    Icons.refresh_rounded,
                    color: Colors.blue.shade700,
                  ),
                ),
              ),
            ),*/
            const SizedBox(width: 8),

            /// Show search icon only when search is NOT active
            Obx(
                  () => GestureDetector(
                onTap: controller.toggleSearch,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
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
            const SizedBox(width: 8),
            HomeUnread(
              initial: FirebaseAuth.instance.currentUser?.uid,
              accounts: () => FirebaseAuth.instance.authStateChanges().map((user) => user?.uid),
              watch: dashboardUnread,
              builder: (context, snapshot) {
                final unread = snapshot.data ?? 0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.notifications_outlined,
                          color: Colors.blue.shade700,
                        ),
                        onPressed: () => Get.toNamed(AppRoutes.notificationScreen),
                      ),
                    ),
                    if (unread > 0)
                      Positioned(
                        right: -3,
                        top: -5,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 18),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: Obx(() {
          // Full page shimmer only during initial load
          if (controller.isLoading.value) {
            return _buildShimmerLoading(); // your full shimmer
          }

          return Stack(
            children: [
              Obx(() {
                final loading = controller.isShopsLoading.value;
                final rows = loading && controller.filteredShops.isEmpty
                    ? <ShopModel>[] : controller.filteredShops.toList(growable: false);
              final header = Column(
                children: [
                  Divider(
                    height: 2,
                    color: AppColors.white.withOpacity(0.5),
                    thickness: 5.5,
                  ),
                  // Categories always stay visible
                  _buildCategoriesSection(controller),

                  Divider(
                    height: 2,
                    color: AppColors.white.withOpacity(0.5),
                    thickness: 2,
                  ),
                  const SizedBox(height: 10),

                  // Shops section with its own loading
                  _buildShopsSection(controller),
                ],
              );
                return LazyShopFeed(
                  shops: rows,
                  header: header,
                  footer: _shopFeedFooter(controller),
                  card: (shop) => Obx(() => buildShopCard(
                    shop, controller.displayProductsForShop(shop),
                  )),
                );
              }),
              if (controller.isSearchActive.value)
                Positioned(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: _buildSearchBar(),
                  ),
                ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: _FetchingShopsIndicator(),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // Search Bar Widget
  Widget _buildSearchBar() {
    final controller = Get.find<CustomerDashboardController>();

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
          onSubmitted: controller.submitSearch,
          decoration: InputDecoration(
            hintText: 'Search shops, products...',
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
            suffixIcon: Obx(
                  () =>
              controller.hasSearchText.value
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

  // Categories Section
  Widget _buildCategoriesSection(CustomerDashboardController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Padding(
        //   padding: const EdgeInsets.symmetric(horizontal: 10),
        //   child: Row(
        //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //     children: [
        //       const Text(
        //         "Categories",
        //         style: TextStyle(
        //           fontSize: 16,
        //           fontWeight: FontWeight.bold,
        //           color: Colors.black87,
        //         ),
        //       ),
        //       TextButton(
        //         onPressed: controller.selectAll,
        //         child: Text(
        //           'Clear All',
        //           style: TextStyle(
        //             fontSize: 12,
        //             color: Colors.blue.shade700,
        //             fontWeight: FontWeight.w600,
        //           ),
        //         ),
        //       ),
        //     ],
        //   ),
        // ),
        SizedBox(
          height: 105,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            children: [
              _buildCategoryChip(
                name: 'All',
                icon: Icons.grid_view_rounded,
                isSelected: controller.selectedCategoryIds.isEmpty,
                onTap: controller.selectAll,
              ),
              ...controller.categories.map(
                    (cat) => _buildCategoryChip(
                  name: cat.name!,
                  iconUrl: cat.icon,
                  isSelected: controller.selectedCategoryIds.contains(
                    cat.categoryId,
                  ),
                  onTap: () => controller.toggleCategory(cat.categoryId),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Category Chip Widget
 /* Widget _buildCategoryChip({
    required String name,
    String? iconUrl,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 75,
        child: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isSelected ? Colors.blue.shade700 : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color:
                    isSelected
                        ? Colors.blue.withOpacity(0.3)
                        : Colors.black.withOpacity(0.05),
                    blurRadius: isSelected ? 12 : 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child:
              iconUrl != null
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: StableNetworkImage(iconUrl,
                  fit: BoxFit.fill,
                  width: double.infinity,
                  height: double.infinity,

                  // Show fallback icon while loading
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) {
                      return child; // Image loaded → show it
                    }

                    // Placeholder during loading
                    return Center(
                      child: Icon(
                        icon ?? Icons.category,
                        color:
                        isSelected
                            ? Colors.white
                            : Colors.blue.shade700,
                        size: 32,
                      ),
                    );
                  },

                  // Show fallback icon if image fails to load
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Icon(
                        icon ?? Icons.category,
                        color:
                        isSelected
                            ? Colors.white
                            : Colors.blue.shade700,
                        size: 32,
                      ),
                    );
                  },

                  // Optional: Apply color blend only when loaded successfully
                  // color: isSelected ? Colors.white : null,
                  colorBlendMode: isSelected ? BlendMode.srcIn : null,
                ),
              )
                  : Icon(
                icon ?? Icons.category,
                color: isSelected ? Colors.white : Colors.blue.shade700,
                size: 32,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: isSelected ? Colors.blue.shade700 : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }*/
  Widget _buildCategoryChip({
    required String name,
    String? iconUrl,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    // Check if the URL is the default Firebase logo
    final bool isDefaultLogoUrl =
        iconUrl?.contains('categories%2Ficons%2Flogowithbg.png') ?? false;

    // Check if a custom network image is available
    final bool hasValidImageUrl =
        iconUrl != null &&
            iconUrl.trim().isNotEmpty &&
            !isDefaultLogoUrl;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 75,
        child: Column(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isSelected ? Colors.blue.shade700 : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? Colors.blue.withOpacity(0.3)
                        : Colors.black.withOpacity(0.05),
                    blurRadius: isSelected ? 12 : 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: hasValidImageUrl
                // Show custom Firebase image
                    ? StableNetworkImage(iconUrl,
                  fit: BoxFit.fill,
                  width: double.infinity,
                  height: double.infinity,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) {
                      return child;
                    }

                    return Image.asset(
                      ProjectImages.playstoreIcon,
                      fit: BoxFit.fill,
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset(
                      ProjectImages.playstoreIcon,
                      fit: BoxFit.fill,
                    );
                  },
                )

                // Keep All category icon
                    : icon != null && name == 'All'
                    ? Icon(
                  icon,
                  color: isSelected
                      ? Colors.white
                      : Colors.blue.shade700,
                  size: 32,
                )

                // Default category image
                    : Image.asset(
                  ProjectImages.playstoreIcon,
                  fit: BoxFit.fill,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: isSelected
                    ? Colors.blue.shade700
                    : Colors.grey[700],
                fontWeight:
                isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Updated _buildShopsSection
  Widget _buildShopsSection(CustomerDashboardController controller) {
    final locationService = Get.find<GlobalLocationService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Obx(
                    () => Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: "Nearby Shops ",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      TextSpan(
                        text:
                        "Within (${locationService.radius.value.toStringAsFixed(1)} km radius)",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
             /* Obx(
                    () => Container(padding: EdgeInsets.symmetric(horizontal: 6,vertical: 6),
                  decoration: BoxDecoration(

                    //color: Colors.white,
                     color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IconButton(
                    tooltip: 'Refresh nearby shops',
                    onPressed:
                    controller.isShopsLoading.value ||
                        controller.showFetchingShopsIndicator.value
                        ? null
                        : controller.refreshDashboard,
                    icon:
                    controller.isShopsLoading.value ||
                        controller.showFetchingShopsIndicator.value
                        ? SizedBox(
                      width: 1,
                      height: 1,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.blue.shade700,
                      ),
                    )
                        : Icon(
                      Icons.refresh_rounded,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
              ),*/

             /* Obx(() {
                final bool isRefreshing =
                    controller.isShopsLoading.value ||
                        controller.showFetchingShopsIndicator.value;

                return Tooltip(
                  message: 'Refresh nearby shops',
                  child: Material(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: isRefreshing ? null : controller.refreshDashboard,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: isRefreshing
                              ? CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.blue.shade700,
                          )
                              : Icon(
                            Icons.refresh_rounded,
                            size: 14,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
              Obx(
                    () => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${controller.filteredShops.length} Shops',
                    style: TextStyle(
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),*/
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Obx(() {
                    final bool isRefreshing =
                        controller.isShopsLoading.value ||
                            controller.showFetchingShopsIndicator.value;

                    return Tooltip(
                      message: 'Refresh nearby shops',
                      child: Material(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap:
                          isRefreshing
                              ? null
                              : controller.refreshDashboard,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal:10,
                              vertical: 8
                            ),
                            child: SizedBox(
                              width: 14,
                              height: 14,
                              child:
                              isRefreshing
                                  ? CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.blue.shade700,
                              )
                                  : Icon(
                                Icons.refresh_rounded,
                                size: 14,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),

                  // Small distance between refresh and "7 Shops"
                  const SizedBox(width: 4),

                  Obx(
                        () => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${controller.filteredShops.length} Shops',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

      ],
    );
  }

  Widget _shopFeedFooter(CustomerDashboardController controller) {
    return Obx(() {
          if (controller.isShopsLoading.value && controller.filteredShops.isEmpty) {
            return _buildShopsShimmer();
          }

          final searching = controller.searchQuery.value.isNotEmpty;
          final busy = searching && (controller.searchingMore.value ||
              controller.productLoadingShopIds.isNotEmpty);
          final more = searching && controller.canSearchMore;
          final deeper = Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(child: busy
                ? const LinearProgressIndicator()
                : OutlinedButton.icon(
                    icon: const Icon(Icons.search),
                    onPressed: controller.searchMoreProducts,
                    label: const Text('Search more products'),
                  )),
          );
          if (controller.filteredShops.isEmpty) {
            if (busy || more) {
              return Column(children: [
                Text(busy ? 'Searching products…' : 'No matches in the products checked so far.'),
                deeper,
              ]);
            }
            return _buildEmptyState(searching);
          }

          return Column(
            children: [
              if (busy || more) deeper,
              if (controller.hasMoreShops.value || controller.matchingShopCount.value >
                  controller.filteredShops.length)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    children: [
                      Text(
                        'Showing ${controller.filteredShops.length} of '
                        '${controller.matchingShopCount.value} shops',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: controller.isLoadingMoreShops.value
                            ? null
                            : controller.loadMoreShops,
                        icon: controller.isLoadingMoreShops.value
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.expand_more),
                        label: Text(
                          controller.isLoadingMoreShops.value
                              ? 'Loading shops...'
                              : 'Load 20 more shops',
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
    });
  }

  // Shop Card Widget





  // Empty State
  Widget _buildEmptyState([bool isSearching = false]) {
    final locationService = Get.find<GlobalLocationService>();

    final bool hasValidLocation =
        locationService.latitude.value != 0.0 &&
            locationService.longitude.value != 0.0 &&
            locationService.radius.value > 0;

    String mainMessage;
    String subMessage;
    String? locationDetail;

    if (isSearching) {
      mainMessage = 'No results found';
      subMessage = 'Try different keywords or refine your search';
      locationDetail = null;
    } else {
      // Show current location name + radius in the message
      final currentLocation = locationService.displayLocation.value;
      final currentRadius = locationService.radius.value.toStringAsFixed(1);

      mainMessage = 'No shops available';
      subMessage = 'There are no shops to show right now';
      locationDetail = '$currentLocation • ${currentRadius} km radius';
    }

    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white30,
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
          mainAxisSize: MainAxisSize.min,

          children: [
            Icon(
              isSearching
                  ? Icons.search_off
                  : (!hasValidLocation
                  ? Icons.location_disabled
                  : Icons.store_outlined),
              size: 60,
              color: Colors.grey[500],
            ),
            const SizedBox(height: 16),
            Text(
              mainMessage,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              subMessage,
              style: TextStyle(
                fontSize: 10,
                color: Colors.black54,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (locationDetail != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  textAlign: TextAlign.center,
                  locationDetail,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (!isSearching)
              Text(
                'Try increasing the radius or selecting a different area',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }

  // Shimmer Loading Effect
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

        // Categories Shimmer
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 24,
              width: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 6,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Column(
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),

                      const SizedBox(height: 8),
                      Container(
                        width: 70,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),

        // Shops Shimmer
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
        const SizedBox(height: 16),
        ...List.generate(3, (index) => _buildShopCardShimmer()),
      ],
    );
  }

  Widget _buildShopCardShimmer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 16,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 12,
                        width: 150,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 12,
                        width: 100,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 16,
              width: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 10, // or whatever height you actually need
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16), // optional
                children: List.generate(
                  3,
                      (index) => Container(
                    width: 140,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      // boxShadow: [BoxShadow(...)] // if you want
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

  Widget _buildShopsShimmer() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Shimmer cards (repeat 3-4 fake shop cards)
        ...List.generate(
          4, // Show 4 shimmering placeholders
              (index) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: Container(
                height: 220, // Approximate height of one shop card
                decoration: BoxDecoration(
                  color: Colors.white54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    // Logo + info row
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: Colors.white30,
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 16,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.white30,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 12,
                                  width: 180,
                                  decoration: BoxDecoration(
                                    color: Colors.white30,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Banner/product placeholder
                    Container(
                      height: 120,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white30,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GreetingCuboid extends StatefulWidget {
  const _GreetingCuboid({
    super.key,
    required this.greetingText,
    required this.defaultText,
    required this.startOnDefaultFace,
    required this.startAnimation,
    required this.onAnimationCompleted,
  });

  final String greetingText;
  final String defaultText;
  final bool startOnDefaultFace;
  final bool startAnimation;
  final VoidCallback onAnimationCompleted;

  @override
  State<_GreetingCuboid> createState() => _GreetingCuboidState();
}

class _GreetingCuboidState extends State<_GreetingCuboid>
    with SingleTickerProviderStateMixin {
  static const Duration _greetingHoldDuration = Duration(seconds: 3);
  static const Duration _rotationDuration = Duration(milliseconds: 900);

  late final AnimationController _controller;
  late final Animation<double> _rotation;
  Timer? _holdTimer;
  bool _rotationScheduled = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: _rotationDuration,
      value: widget.startOnDefaultFace ? 1.0 : 0.0,
    );

    _rotation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );

    if (!widget.startOnDefaultFace && widget.startAnimation) {
      _scheduleRotation();
    }
  }

  @override
  void didUpdateWidget(covariant _GreetingCuboid oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!widget.startOnDefaultFace &&
        widget.startAnimation &&
        !oldWidget.startAnimation) {
      _scheduleRotation();
    }
  }

  void _scheduleRotation() {
    if (_rotationScheduled || _controller.value >= 1.0) return;

    _rotationScheduled = true;
    _holdTimer?.cancel();
    _holdTimer = Timer(_greetingHoldDuration, _rotateToDefaultFace);
  }

  Future<void> _rotateToDefaultFace() async {
    if (!mounted) return;

    await _controller.forward();
    if (mounted) {
      widget.onAnimationCompleted();
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 145,
      height: 27,
      child: AnimatedBuilder(
        animation: _rotation,
        builder: (context, _) {
          final double angle = math.pi * _rotation.value;
          final bool showDefaultFace = angle > math.pi / 2;
          final double visibleAngle =
          showDefaultFace ? angle - math.pi : angle;

          final Matrix4 transform = Matrix4.identity()
            ..setEntry(3, 2, 0.0022)
            ..rotateX(visibleAngle);

          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: _buildFace(
              showDefaultFace ? widget.defaultText : widget.greetingText,
              isDefaultFace: showDefaultFace,
              rotationProgress: _rotation.value,
            ),
          );
        },
      ),
    );
  }

  Widget _buildFace(
      String text, {
        required bool isDefaultFace,
        required double rotationProgress,
      }) {
    final double edgeShadow =
        math.sin(math.pi * rotationProgress).abs() * 0.22;

    return Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors:
          isDefaultFace
              ? [Colors.white24, Colors.white10]
              : [Colors.white30, Colors.white12],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12 + edgeShadow),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white,
          fontSize: isDefaultFace ? 14 : 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
/*cass _GreetingCuboid extends StatefulWidget {
  const _GreetingCuboid({
    super.key,
    required this.greetingText,
    required this.defaultChild,
    required this.startOnDefaultFace,
    required this.startAnimation,
    required this.onAnimationCompleted,
  });

  final String greetingText;
  final Widget defaultChild;
  final bool startOnDefaultFace;
  final bool startAnimation;
  final VoidCallback onAnimationCompleted;

  @override
  State<_GreetingCuboid> createState() =>
      _GreetingCuboidState();
}

class _GreetingCuboidState extends State<_GreetingCuboid>
    with SingleTickerProviderStateMixin {
  static const Duration _greetingDuration =
  Duration(seconds: 3);

  static const Duration _rotationDuration =
  Duration(milliseconds: 900);

  late final AnimationController _animationController;
  late final Animation<double> _rotation;

  Timer? _greetingTimer;
  bool _rotationScheduled = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: _rotationDuration,
      value: widget.startOnDefaultFace ? 1 : 0,
    );

    _rotation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    );

    if (!widget.startOnDefaultFace &&
        widget.startAnimation) {
      _scheduleRotation();
    }
  }

  @override
  void didUpdateWidget(
      covariant _GreetingCuboid oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (!widget.startOnDefaultFace &&
        widget.startAnimation &&
        !oldWidget.startAnimation) {
      _scheduleRotation();
    }
  }

  void _scheduleRotation() {
    if (_rotationScheduled ||
        _animationController.value >= 1) {
      return;
    }

    _rotationScheduled = true;
    _greetingTimer?.cancel();

    _greetingTimer = Timer(
      _greetingDuration,
      _rotateToDefaultFace,
    );
  }

  Future<void> _rotateToDefaultFace() async {
    if (!mounted) return;

    await _animationController.forward();

    if (mounted) {
      widget.onAnimationCompleted();
    }
  }

  @override
  void dispose() {
    _greetingTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Uses all available AppBar title space
      width: double.infinity,
      height: 46,
      child: AnimatedBuilder(
        animation: _rotation,
        builder: (context, child) {
          final double angle =
              math.pi * _rotation.value;

          final bool showDefaultFace =
              angle > math.pi / 2;

          final double visibleAngle =
          showDefaultFace
              ? angle - math.pi
              : angle;

          final Matrix4 transform =
          Matrix4.identity()
            ..setEntry(3, 2, 0.0022)
            ..rotateX(visibleAngle);

          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: _buildFace(
              showDefaultFace
                  ? widget.defaultChild
                  : Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.greetingText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              isDefaultFace: showDefaultFace,
            ),
          );
        },
      ),
    );
  }

  Widget _buildFace(
      Widget child, {
        required bool isDefaultFace,
      }) {
    return Container(
      width: double.infinity,
      height: 46,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors:
          isDefaultFace
              ? [
            Colors.white24,
            Colors.white10,
          ]
              : [
            Colors.white30,
            Colors.white12,
          ],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white24,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}*/
/*class _FetchingShopsIndicator extends StatefulWidget {
  const _FetchingShopsIndicator();

  @override
  State<_FetchingShopsIndicator> createState() =>
      _FetchingShopsIndicatorState();
}

class _FetchingShopsIndicatorState
    extends State<_FetchingShopsIndicator> {
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();

    Future<void>.delayed(const Duration(seconds: 7), () {
      if (!mounted) return;

      setState(() {
        _isVisible = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) {
      return const SizedBox.shrink();
    }

    return Center(
      child: Container(
        constraints: const BoxConstraints(
         // minWidth: 350,//250,
          maxWidth: double.infinity,
          minHeight: 150,//85,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 30,
          vertical: 22,
        ),
        decoration: BoxDecoration(
          // Slightly transparent white background
          color: Colors.white.withOpacity(0.88),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withOpacity(0.7),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 24,
              spreadRadius: 2,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 18),
            const Text(
              'Fetching shops...',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}*/

/*class _FetchingShopsIndicator extends StatelessWidget {
  const _FetchingShopsIndicator();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CustomerDashboardController>();

    return Obx(() {
      // Continue showing while the main shops query is running.
      if (controller.isShopsLoading.value) {
        return _buildIndicator();
      }

      // No shops found, so remove the indicator.
      if (controller.shops.isEmpty) {
        return const SizedBox.shrink();
      }

      // Monitor only the first four shops.
      final firstFourShopIds = controller.shops
          .take(6)//(4)
          .map((shop) => shop.shopId)
          .toList();

      final firstFourAreLoading = firstFourShopIds.any(
        controller.productLoadingShopIds.contains,
      );

      // Hide after the first four shops finish loading.
      if (!firstFourAreLoading) {
        return const SizedBox.shrink();
      }

      return _buildIndicator();
    });
  }

  Widget _buildIndicator() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(
          minWidth: 250,
          minHeight: 85,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 30,
          vertical: 22,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.88),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withOpacity(0.7),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 24,
              spreadRadius: 2,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 18),
            const Text(
              'Fetching shops...',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}*/
class _FetchingShopsIndicator extends StatelessWidget {
  const _FetchingShopsIndicator();

  @override
  Widget build(BuildContext context) {
    final controller =
    Get.find<CustomerDashboardController>();

    return Obx(() {
      if (!controller.showFetchingShopsIndicator.value) {
        return const SizedBox.shrink();
      }

      return Center(
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 250,
            minHeight: 85,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 30,
            vertical: 22,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.88),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.7),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 24,
                spreadRadius: 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 18),
              const Text(
                'Fetching shops...',
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

Stream<int> dashboardUnread(String? uid) {
  if(uid==null)return Stream.value(0);
  final user=FirebaseFirestore.instance.collection('users').doc(uid);
  Stream<int> legacy()=>user.collection('notifications').where('isRead',isEqualTo:false).limit(100).snapshots().map((s)=>s.size);
  if(!const bool.fromEnvironment('UNREAD_COUNTER'))return legacy();
  return user.collection('stats').doc('summary').snapshots().asyncMap((doc)async{
    final count=doc.data()?['unreadCount'];
    if(count is int)return count;
    return (await user.collection('notifications').where('isRead',isEqualTo:false).count().get()).count??0;
  });
}
