import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/widgets/shopcard.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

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
          backgroundColor: AppColors.success.withOpacity(0.5),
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
                Text(
                  'Hello, ${UserGlobal.instance.fullName ?? 'Guest'}! ',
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
            );
          }),
          actions: [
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
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseAuth.instance.currentUser == null
                  ? const Stream.empty()
                  : FirebaseFirestore.instance
                      .collection('users')
                      .doc(FirebaseAuth.instance.currentUser!.uid)
                      .collection('notifications')
                      .where('isRead', isEqualTo: false)
                      .snapshots(),
              builder: (context, snapshot) {
                final unread = snapshot.data?.docs.length ?? 0;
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
              ListView(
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
              ),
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
          onChanged: (value) {
            // Optional: you can keep this for extra safety
            controller.searchQuery.value = value.trim();
          },
          decoration: InputDecoration(
            hintText: 'Search shops, products...',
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
  Widget _buildCategoryChip({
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
                        child: StableNetworkImage(
                          iconUrl,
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
                    '${controller.shops.length} Shops',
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
        ),
        const SizedBox(height: 10),

        // Shops content with loading state
        Obx(() {
          if (controller.isShopsLoading.value) {
            return _buildShopsShimmer();
          }

          if (controller.filteredShops.isEmpty) {
            return _buildEmptyState(controller.searchQuery.value.isNotEmpty);
          }

          return Column(
            children:
                controller.filteredShops.map((shop) {
                  final products = controller.shopProducts[shop.shopId] ?? [];
                  return buildShopCard(shop, products);
                }).toList(),
          );
        }),
      ],
    );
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

      mainMessage = 'No shops found nearby';
      subMessage = 'We couldn\'t find any shops in your selected area';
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
