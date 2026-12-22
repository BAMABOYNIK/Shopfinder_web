import 'package:shopfinder/app/widgets/shop_product_grid.dart';
import 'package:shopfinder/app/widgets/stable_network_image.dart';
/*
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/customer/customers_shop_details/widget/customer_shop_detail_productcard.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/shop_collection_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../widgets/insight_gallery.dart';
import '../../../data/models/product_model.dart';
import 'customers_shop_details_controller.dart';

class CustomersShopDetailsScreen extends StatefulWidget {
  const CustomersShopDetailsScreen({super.key});

  @override
  State<CustomersShopDetailsScreen> createState() =>
      _CustomersShopDetailsScreenState();
}

class _CustomersShopDetailsScreenState
    extends State<CustomersShopDetailsScreen> {
  final controller = Get.find<CustomersShopDetailsController>();

  static const _green = Color(0xFF08A85A);
  static const _text = Color(0xFF171717);
  static const _muted = Color(0xFF666666);
  static const _line = Color(0xFFEDEDED);
  static const _pageBg = Color(0xFFFCFCFC);

  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _green,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _pageBg,
        body: SafeArea(
          top: true,
          bottom: false,
          child: Obx(() {
            if (controller.isLoading.value) return _buildShimmer();

            final shop = controller.shop.value;
            if (shop == null) {
              return const Center(child: Text('Shop not found'));
            }

            return RefreshIndicator(
              color: _green,
              onRefresh: controller.refreshData,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _buildTopSection(context, shop)),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _TabsHeaderDelegate(
                      child: _buildTabs(),
                      height: 58,
                    ),
                  ),
                  ..._buildSelectedTabSlivers(shop),
                  const SliverToBoxAdapter(child: SizedBox(height: 44)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  List<Widget> _buildSelectedTabSlivers(ShopModel shop) {
    switch (_selectedTab) {
      case 1:
        return [
          SliverToBoxAdapter(child: _buildAboutSection(shop)),
        ];
      case 2:
        return [
          SliverToBoxAdapter(child: _buildReviewsSection()),
        ];
      case 0:
      default:
        return [
          if (controller.banners.isNotEmpty)
            SliverToBoxAdapter(child: _buildBannerStrip()),
          if (shop.visibleInsightImages.isNotEmpty)
            SliverToBoxAdapter(
              child: InsightGalleryStrip(
                images: shop.visibleInsightImages,
                title: 'Insights',
              ),
            ),
          SliverToBoxAdapter(child: _buildDiscoveryCategoryProducts()),
          SliverToBoxAdapter(child: _buildAllProducts()),
        ];
    }
  }

  Widget _buildTopSection(BuildContext context, ShopModel shop) {
    // Requirement: use the shop image itself as the large top image.
    final heroImage = (shop.shopImages?.isNotEmpty ?? false)
        ? shop.shopImages!.first
        : (shop.shopLogo ?? '');
    final description = (shop.description ?? '').trim();
    final address = _formatAddress(shop.address);

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                width: double.infinity,
                height: 205,
                child: CachedNetworkImage(
                  imageUrl: heroImage,
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: const Color(0xFFE8F1E9)),
                  errorWidget: (_, __, ___) => Container(
                    color: const Color(0xFFE8F1E9),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.storefront_rounded,
                      size: 62,
                      color: _green,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 14,
                child: _topRoundButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ),
              Positioned(
                right: 16,
                top: 14,
                child: _topRoundButton(
                  icon: Icons.search_rounded,
                  onTap: () => controller.isSearchOpen.value = true,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    shop.shopName ?? 'Shop',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 23,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (shop.shopVerified == true)
                  _statusChip(
                    icon: Icons.verified_rounded,
                    label: 'Verified',
                    color: _green,
                  ),
                if (shop.shopVerified == true) const SizedBox(width: 7),
                Obx(
                  () => _statusChip(
                    icon: Icons.circle,
                    label: controller.isShopOpen.value ? 'Open Now' : 'Closed',
                    color: controller.isShopOpen.value
                        ? _green
                        : Colors.redAccent,
                    iconSize: 9,
                  ),
                ),
              ],
            ),
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 9),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  color: _muted,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: InkWell(
              onTap: address == 'Location not added'
                  ? null
                  : controller.openGoogleMaps,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 18,
                    color: _green,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      address,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(child: _followButton()),
                const SizedBox(width: 12),
                _actionButton(Icons.phone_outlined, controller.callShop),
                const SizedBox(width: 12),
                _actionButton(
                  Icons.location_on_outlined,
                  controller.openGoogleMaps,
                ),
                const SizedBox(width: 12),
                _actionButton(Icons.email_outlined, controller.emailShop),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _statusChip({
    required IconData icon,
    required String label,
    required Color color,
    double iconSize = 14,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _topRoundButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withOpacity(.94),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 22, color: const Color(0xFF3A3A3A)),
        ),
      ),
    );
  }

  Widget _followButton() {
    return Obx(() {
      final busy = controller.isFollowBusy.value;
      final following = controller.isFollowing.value;

      return SizedBox(
        height: 46,
        child: ElevatedButton(
          onPressed: controller.canFollowCurrentShop && !busy
              ? controller.toggleFollow
              : null,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: following ? Colors.white : _green,
            disabledBackgroundColor:
            following ? Colors.white : _green.withOpacity(.55),
            foregroundColor: following ? _green : Colors.white,
            disabledForegroundColor: following ? _green : Colors.white,
            side: following
                ? const BorderSide(color: _green)
                : BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: busy
              ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: following ? _green : Colors.white,
            ),
          )
              : Text(
                  following ? 'Following' : 'Follow',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      );
    });
  }

  Widget _actionButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFF8F8F8),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 58,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE8E8E8)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFF4D4D4D)),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      height: 58,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          _tab('Products', 0),
          _tab('About', 1),
          _tab('Reviews', 2),
        ],
      ),
    );
  }

  Widget _tab(String label, int index) {
    final selected = _selectedTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? _green : const Color(0xFF3F3F3F),
                ),
              ),
            ),
            if (selected)
              Container(
                height: 2.5,
                margin: const EdgeInsets.symmetric(horizontal: 32),
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerStrip() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 18, 0, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 20),
            child: Text(
              'Banners & Offers',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _text,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 125,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: controller.banners.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, index) {
                final url = controller.banners[index];
                return ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 230,
                    child: CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: const Color(0xFFF3F3F3)),
                      errorWidget: (_, __, ___) => Container(
                        color: const Color(0xFFF3F3F3),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: _muted,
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

  static const List<Map<String, String>> _discoveryCategories = [
    {'key': 'newInArea', 'label': 'Newly Known'},
    {'key': 'recommended', 'label': 'Recommended by Shop'},
    {'key': 'trending', 'label': 'Trending in This Shop'},
    {'key': 'premium', 'label': 'Premium'},
  ];

  /// These sections use the SAME `products.categories` field that the
  /// shopkeeper dashboard writes through `assignCategoryToProduct`.
  Widget _buildDiscoveryCategoryProducts() {
    return Obx(() {
      final active = controller.recentProducts
          .where((p) => p.isDeleted != true)
          .toList();

      final sections = <Map<String, dynamic>>[];
      for (final config in _discoveryCategories) {
        final key = config['key']!;
        final products = active
            .where((p) => (p.categories ?? const <String>[]).contains(key))
            .toList();
        if (products.isNotEmpty) {
          sections.add({
            'key': key,
            'label': config['label']!,
            'products': products,
          });
        }
      }

      if (sections.isEmpty) return const SizedBox.shrink();

      return Container(
        color: Colors.white,
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: sections.map((section) {
            final products = section['products'] as List;
            final key = section['key'] as String;
            final label = section['label'] as String;
            return Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        _discoveryIcon(key),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _text,
                            ),
                          ),
                        ),
                        Text(
                          '${products.length}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 218,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: products.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, index) => SizedBox(
                        width: 155,
                        child: customerShopDetailProductCard(
                          products[index],
                          badgeLabel: label,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      );
    });
  }

  Widget _discoveryIcon(String key) {
    final icon = switch (key) {
      'newInArea' => Icons.fiber_new_rounded,
      'recommended' => Icons.thumb_up_alt_rounded,
      'trending' => Icons.trending_up_rounded,
      'premium' => Icons.workspace_premium_rounded,
      _ => Icons.star_rounded,
    };
    return Icon(icon, size: 19, color: _green);
  }

  /// Full catalogue with the same shop-defined collection hierarchy that the
  /// shopkeeper sees on their dashboard. Customers can only browse/filter it.
  Widget _buildAllProducts() {
    return Obx(() {
      final products = controller.filterBySelectedCollection(
        controller.recentProducts,
      );
      final roots = controller.rootCollections;
      final root = controller.selectedRootCollection;
      final subs = controller.selectedSubCollections;
      final sub = controller.selectedSubCollection;
      final thirds = controller.selectedThirdCollections;
      final selectedLabel = controller.selectedCollectionLabel;

      return Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Collections',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _text,
              ),
            ),
            const SizedBox(height: 10),
            _customerCollectionStrip(
              items: roots,
              selectedId: controller.selectedCollectionId.value,
              size: 54,
              includeAll: true,
              onAll: () => controller.selectCollection(null),
              onSelect: controller.selectCollection,
            ),
            if (root != null && subs.isNotEmpty) ...[
              const SizedBox(height: 2),
              _customerCollectionStrip(
                items: subs,
                selectedId: controller.selectedSubCollectionId.value,
                size: 49,
                onSelect: controller.selectSubCollection,
              ),
            ],
            if (sub != null && thirds.isNotEmpty) ...[
              const SizedBox(height: 2),
              _customerCollectionStrip(
                items: thirds,
                selectedId: controller.selectedThirdCollectionId.value,
                size: 45,
                onSelect: controller.selectThirdCollection,
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                ),
                Text(
                  '${products.length} product${products.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (products.isEmpty)
              Container(
                height: 120,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F8F8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _line),
                ),
                child: Text(
                  selectedLabel == 'All'
                      ? 'No products yet'
                      : 'No products in $selectedLabel',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: products.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: .78,
                ),
                itemBuilder: (_, index) {
                  final product = products[index];
                  return customerShopDetailProductCard(
                    product,
                    badgeLabel: _primaryDiscoveryLabel(product),
                  );
                },
              ),
          ],
        ),
      );
    });
  }

  Widget _customerCollectionStrip({
    required List<ShopCollectionModel> items,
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
        separatorBuilder: (_, __) => const SizedBox(width: 3),
        itemBuilder: (_, index) {
          if (includeAll && index == 0) {
            return _customerCollectionCircle(
              label: 'All',
              icon: Icons.apps_rounded,
              selected: selectedId.isEmpty,
              onTap: onAll ?? () {},
              size: size,
            );
          }

          final item = items[index - leadingCount];
          return _customerCollectionCircle(
            label: item.name,
            selected: selectedId == item.collectionId,
            onTap: () => onSelect(item.collectionId),
            size: size,
          );
        },
      ),
    );
  }

  Widget _customerCollectionCircle({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required double size,
    IconData? icon,
  }) {
    final cleanLabel = label.trim();
    final initial = cleanLabel.isEmpty
        ? '?'
        : cleanLabel.substring(0, 1).toUpperCase();

    return SizedBox(
      width: size + 22,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: selected ? _green : _text,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? const Color(0xFFE7F7EF)
                      : const Color(0xFFF7F7F7),
                  border: Border.all(
                    color: selected ? _green : const Color(0xFFE2E2E2),
                    width: selected ? 2.5 : 1.4,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: _green.withOpacity(.14),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: icon != null
                    ? Icon(icon, color: _green, size: size * .43)
                    : Text(
                        initial,
                        style: TextStyle(
                          color: selected ? _green : _text,
                          fontSize: size * .34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _primaryDiscoveryLabel(dynamic product) {
    final categories = (product.categories ?? const <String>[]) as List<String>;

    // Premium replaces the old customer-facing special marker, so keep it as
    // the highest-priority badge when a product has multiple placements.
    if (categories.contains('premium')) return 'Premium';

    for (final config in _discoveryCategories) {
      if (config['key'] == 'premium') continue;
      if (categories.contains(config['key'])) return config['label'];
    }
    return null;
  }

  Widget _buildAboutSection(ShopModel shop) {
    final phone = (shop.shopPhone ?? '').trim();
    final email = (shop.email ?? '').trim();
    final address = _formatAddress(shop.address);
    final categories = (shop.shopCategories ?? const [])
        .map((item) {
          if (item is Map) {
            return (item['categoryName'] ?? item['name'] ?? '')
                .toString()
                .trim();
          }
          return item.toString().trim();
        })
        .where((e) => e.isNotEmpty)
        .toList();

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Shop Information',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 18),
            _detailRow(
              Icons.category_outlined,
              'Categories',
              categories.join(', '),
            ),
          ],
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 16),
            _detailRow(
              Icons.phone_outlined,
              'Mobile',
              phone,
              onTap: controller.callShop,
            ),
          ],
          if (email.isNotEmpty) ...[
            const SizedBox(height: 16),
            _detailRow(
              Icons.email_outlined,
              'Email',
              email,
              onTap: controller.emailShop,
            ),
          ],
          const SizedBox(height: 16),
          _detailRow(
            Icons.location_on_outlined,
            'Address',
            address,
            onTap: address == 'Location not added'
                ? null
                : controller.openGoogleMaps,
          ),
          if ((shop.subCategory ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _detailRow(
              Icons.storefront_outlined,
              'Type',
              shop.subCategory!.trim(),
            ),
          ],
          if (shop.shopImages?.isNotEmpty ?? false) ...[
            const SizedBox(height: 26),
            _buildGalleryStrip(shop.shopImages!),
          ],
          if (shop.weeklyTiming != null && shop.weeklyTiming!.isNotEmpty) ...[
            const SizedBox(height: 26),
            const Text(
              'Business Hours',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _text,
              ),
            ),
            const SizedBox(height: 12),
            ..._timingRows(shop.weeklyTiming!),
          ],
        ],
      ),
    );
  }

  Widget _buildGalleryStrip(List<String> images) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Shop Gallery',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _text,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) => ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 132,
                child: CachedNetworkImage(
                  imageUrl: images[index],
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: const Color(0xFFF3F3F3)),
                  errorWidget: (_, __, ___) => Container(
                    color: const Color(0xFFF3F3F3),
                    alignment: Alignment.center,
                    child: const Icon(Icons.image_outlined, color: _muted),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewsSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 34, 20, 46),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF8F0),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.rate_review_outlined,
              size: 31,
              color: _green,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'No review yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Reviews for this shop will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _green),
          const SizedBox(width: 9),
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _text,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatAddress(Map<String, dynamic>? address) {
    if (address == null || address.isEmpty) return 'Location not added';
    final parts = [
      address['shopNo'],
      address['street'],
      address['area'],
      address['city'],
      address['state'],
      address['pincode'],
    ]
        .where((e) => e != null && e.toString().trim().isNotEmpty)
        .map((e) => e.toString().trim())
        .toList();
    return parts.isEmpty ? 'Location not added' : parts.join(', ');
  }

  List<Widget> _timingRows(Map<String, dynamic> weeklyTiming) {
    const order = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    final rows = <Widget>[];
    for (final day in order) {
      final raw = weeklyTiming[day];
      if (raw is! Map) continue;
      final isClosed = raw['isClosed'] == true;
      final openTime = raw['openTime']?.toString() ?? '';
      final closeTime = raw['closeTime']?.toString() ?? '';
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SizedBox(
                width: 86,
                child: Text(
                  '${day[0].toUpperCase()}${day.substring(1)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  isClosed ? 'Closed' : '$openTime - $closeTime',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isClosed ? Colors.redAccent : _text,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }



  Widget _buildShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(height: 205, color: Colors.white),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Container(height: 120, color: Colors.white),
                const SizedBox(height: 18),
                Container(height: 46, color: Colors.white),
                const SizedBox(height: 24),
                Container(height: 220, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabsHeaderDelegate extends SliverPersistentHeaderDelegate {
  _TabsHeaderDelegate({required this.child, required this.height});

  final Widget child;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _TabsHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}
*/


import 'dart:async';


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_collection_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../widgets/insight_gallery.dart';
import 'customers_shop_details_controller.dart';
import 'widget/customer_shop_detail_productcard.dart';

class CustomersShopDetailsScreen extends StatefulWidget {
  const CustomersShopDetailsScreen({super.key});

  @override
  State<CustomersShopDetailsScreen> createState() =>
      _CustomersShopDetailsScreenState();
}

class _CustomersShopDetailsScreenState
    extends State<CustomersShopDetailsScreen> {
  late final CustomersShopDetailsController controller;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    controller = Get.find<CustomersShopDetailsController>(
      tag: args is Map ? args['qrTag'] as String? : null,
    );
  }
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  static const _green = Color(0xFF08A85A);
  static const _text = Color(0xFF171717);
  static const _muted = Color(0xFF666666);
  static const _line = Color(0xFFEDEDED);
  static const _pageBg = Color(0xFFFCFCFC);
  static const _transition = Duration(milliseconds: 180);

  int _selectedTab = 0;
  String _query = '';
  bool _searchOpen = false;
  bool _previewPhoto = false;
  Timer? _restoreOverlay;

  @override
  void dispose() {
    _restoreOverlay?.cancel();
    _searchFocus.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onPhotoTap() {
    FocusScope.of(context).unfocus();
    _restoreOverlay?.cancel();

    if (!_previewPhoto) {
      setState(() => _previewPhoto = true);
    }

    // Hold the clear photo for four seconds after the fade-out.
    _restoreOverlay = Timer(_transition + const Duration(seconds: 4), () {
      if (mounted) {
        setState(() => _previewPhoto = false);
      }
    });
  }

  void _onSearchChanged(String value) {
    controller.catalogueSearch(value);
    setState(() {
      _query = value.trim().toLowerCase();
      _selectedTab = 0;
    });
  }

  void _openSearch() {
    _restoreOverlay?.cancel();

    setState(() {
      _previewPhoto = false;
      _searchOpen = true;
      _selectedTab = 0;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _searchOpen) {
        _searchFocus.requestFocus();
      }
    });
  }

  void _closeSearch() {
    _searchFocus.unfocus();
    _search.clear();
    controller.catalogueSearch('');

    setState(() {
      _searchOpen = false;
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _green,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _pageBg,
        body: SafeArea(
          bottom: false,
          child: Obx(() {
            if (controller.isLoading.value) return _buildShimmer();

            final shop = controller.shop.value;
            if (shop == null) {
              return const Center(child: Text('Shop not found'));
            }

            final searching = _selectedTab == 0 && _query.isNotEmpty;
            final image = (shop.shopImages?.isNotEmpty ?? false)
                ? shop.shopImages!.first
                : (shop.shopLogo ?? '');

            return RefreshIndicator(
              color: _green,
              onRefresh: controller.refreshData,
              child: CustomScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: _searchOpen ? 1 : 0,
                    ),
                    duration: _transition,
                    curve: Curves.easeOutCubic,
                    child: _buildSearchStrip(),
                    builder: (context, manualSearchFraction, strip) {
                      return SliverPersistentHeader(
                        pinned: true,
                        delegate: _ShopPhotoHeader(
                          strip: strip!,
                          manualSearchFraction: manualSearchFraction,
                          searchRequested: _searchOpen,
                          preview: _previewPhoto,
                          onSearch: _openSearch,
                          onPhotoTap: _onPhotoTap,
                          status: _buildShopStatus(),
                          name: shop.shopName ?? 'Shop',
                          address: _formatAddress(shop.address),
                          image: image,
                          openMap: controller.openGoogleMaps,
                        ),
                      );
                    },
                  ),
                  if (!searching)
                    SliverToBoxAdapter(child: _buildShopDetails(shop)),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _TabsHeaderDelegate(
                      height: 58,
                      child: _buildTabs(),
                    ),
                  ),
                  ..._buildSelectedTabSlivers(shop),
                  const SliverToBoxAdapter(child: SizedBox(height: 44)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildSearchStrip() {
    return Material(
      color: const Color(0xEFFFFFFF),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 16, 6),
        child: Row(
          children: [
            if (_searchOpen)
              IconButton(
                tooltip: 'Close search',
                icon: const Icon(Icons.close),
                onPressed: _closeSearch,
              )
            else
              BackButton(
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            Expanded(
              child: TextField(
                controller: _search,
                focusNode: _searchFocus,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search in this shop',
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _search.clear();
                      _onSearchChanged('');
                    },
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF4F5F4),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShopStatus() {
    return Obx(() {
      final open = controller.isShopOpen.value;

      return AnimatedSwitcher(
        duration: _transition,
        child: Material(
          key: ValueKey(open),
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: _statusChip(
            icon: Icons.circle,
            iconSize: 9,
            label: open ? 'Open Now' : 'Closed',
            color: open ? _green : Colors.redAccent,
          ),
        ),
      );
    });
  }

  List<Widget> _buildSelectedTabSlivers(ShopModel shop) {
    switch (_selectedTab) {
      case 1:
        return [SliverToBoxAdapter(child: _buildAboutSection(shop))];
      case 2:
        return [SliverToBoxAdapter(child: _buildReviewsSection())];
      default:
        if (_query.isNotEmpty) {
          return [_buildAllProducts()];
        }

        return [
          if (controller.banners.isNotEmpty)
            SliverToBoxAdapter(child: _buildBannerStrip()),
          if (shop.visibleInsightImages.isNotEmpty)
            SliverToBoxAdapter(
              child: InsightGalleryStrip(
                images: shop.visibleInsightImages,
                title: 'Insights',
              ),
            ),
          SliverToBoxAdapter(child: _buildDiscoveryCategoryProducts()),
          _buildAllProducts(),
        ];
    }
  }

  Widget _buildShopDetails(ShopModel shop) {
    final description = (shop.description ?? '').trim();

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shop.shopVerified == true)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: _statusChip(
                icon: Icons.verified_rounded,
                label: 'Verified',
                color: _green,
              ),
            ),
          if (description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 9, 20, 0),
              child: Text(
                description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  color: _muted,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Row(
              children: [
                Expanded(child: _followButton()),
                const SizedBox(width: 12),
                _actionButton(Icons.phone_outlined, controller.callShop),
                const SizedBox(width: 12),
                _actionButton(
                  Icons.location_on_outlined,
                  controller.openGoogleMaps,
                ),
                const SizedBox(width: 12),
                _actionButton(Icons.email_outlined, controller.emailShop),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip({
    required IconData icon,
    required String label,
    required Color color,
    double iconSize = 14,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _followButton() {
    return Obx(() {
      final busy = controller.isFollowBusy.value;
      final following = controller.isFollowing.value;

      return SizedBox(
        height: 46,
        child: ElevatedButton(
          onPressed: controller.canFollowCurrentShop && !busy
              ? controller.toggleFollow
              : null,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: following ? Colors.white : _green,
            disabledBackgroundColor:
            following ? Colors.white : _green.withOpacity(.55),
            foregroundColor: following ? _green : Colors.white,
            disabledForegroundColor: following ? _green : Colors.white,
            side: following ? const BorderSide(color: _green) : BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: busy
              ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: following ? _green : Colors.white,
            ),
          )
              : Text(
            following ? 'Following' : 'Follow',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
    });
  }

  Widget _actionButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFF8F8F8),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 58,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE8E8E8)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: const Color(0xFF4D4D4D)),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      height: 58,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          _tab('Products', 0),
          _tab('About', 1),
          _tab('Reviews', 2),
        ],
      ),
    );
  }

  Widget _tab(String label, int index) {
    final selected = _selectedTab == index;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? _green : const Color(0xFF3F3F3F),
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: selected ? 1 : 0,
              duration: _transition,
              child: Container(
                height: 2.5,
                margin: const EdgeInsets.symmetric(horizontal: 32),
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerStrip() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 18, 0, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Banners & Offers',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 125,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: controller.banners.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, index) => ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 230,
                  child: CachedNetworkImage(
                    imageUrl: controller.banners[index],
                    fit: BoxFit.cover,
                    placeholder: (_, __) =>
                        Container(color: const Color(0xFFF3F3F3)),
                    errorWidget: (_, __, ___) => Container(
                      color: const Color(0xFFF3F3F3),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.image_not_supported_outlined,
                        color: _muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _discoveryCategories = <String, String>{
    'newInArea': 'Newly Known',
    'recommended': 'Recommended by Shop',
    'trending': 'Trending in This Shop',
    'premium': 'Premium',
  };

  Widget _buildDiscoveryCategoryProducts() {
    return Obx(() {
      final active = controller.featuredProducts
          .where((product) => product.isDeleted != true)
          .toList();

      final sections = <Widget>[];

      for (final category in _discoveryCategories.entries) {
        final products = active
            .where(
              (product) => product.categories?.contains(category.key) ?? false,
        )
            .toList();

        if (products.isEmpty) continue;

        sections.add(
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      _discoveryIcon(category.key),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          category.value,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _text,
                          ),
                        ),
                      ),
                      Text(
                        '${products.length}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 218,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, index) => SizedBox(
                      width: 155,
                      child: customerShopDetailProductCard(
                        products[index],
                        badgeLabel: category.value,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (sections.isEmpty) return const SizedBox.shrink();

      return Container(
        color: Colors.white,
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: sections,
        ),
      );
    });
  }

  Widget _discoveryIcon(String key) {
    final icon = switch (key) {
      'newInArea' => Icons.fiber_new_rounded,
      'recommended' => Icons.thumb_up_alt_rounded,
      'trending' => Icons.trending_up_rounded,
      'premium' => Icons.workspace_premium_rounded,
      _ => Icons.star_rounded,
    };

    return Icon(icon, size: 19, color: _green);
  }

  String? _primaryDiscoveryLabel(ProductModel product) {
    final categories = product.categories ?? const <String>[];
    if (categories.contains('premium')) return 'Premium';

    for (final category in _discoveryCategories.entries) {
      if (categories.contains(category.key)) return category.value;
    }

    return null;
  }

  Widget _buildAllProducts() {
    return Obx(() {
      final searching = _query.isNotEmpty;

      // The controller loads recentProducts for the current shop ID.
      final products = searching
          ? controller.recentProducts.where((product) {
        final name = (product.productName ?? '').toLowerCase();
        return product.isDeleted != true && name.contains(_query);
      }).toList()
          : controller.filterBySelectedCollection(controller.recentProducts);

      final partial = controller.hasMoreProducts.value;
      final failed = controller.productsFailed.value;
      final busy = controller.loadingProducts.value;
      final filtered = searching || controller.selectedCollectionId.value.isNotEmpty;
      final count = filtered ? products.length : controller.totalProducts.value;
      final roots = controller.rootCollections;
      final root = controller.selectedRootCollection;
      final subs = controller.selectedSubCollections;
      final sub = controller.selectedSubCollection;
      final thirds = controller.selectedThirdCollections;
      final selectedLabel = controller.selectedCollectionLabel;

      final header = Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!searching) ...[
              const Text(
                'Collections',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _text,
                ),
              ),
              const SizedBox(height: 10),
              _customerCollectionStrip(
                items: roots,
                selectedId: controller.selectedCollectionId.value,
                size: 54,
                includeAll: true,
                onAll: () => controller.selectCollection(null),
                onSelect: controller.selectCollection,
              ),
              if (root != null && subs.isNotEmpty) ...[
                const SizedBox(height: 2),
                _customerCollectionStrip(
                  items: subs,
                  selectedId: controller.selectedSubCollectionId.value,
                  size: 49,
                  onSelect: controller.selectSubCollection,
                ),
              ],
              if (sub != null && thirds.isNotEmpty) ...[
                const SizedBox(height: 2),
                _customerCollectionStrip(
                  items: thirds,
                  selectedId: controller.selectedThirdCollectionId.value,
                  size: 45,
                  onSelect: controller.selectThirdCollection,
                ),
              ],
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    searching ? 'Search results' : selectedLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    ),
                  ),
                ),
                Text(
                  partial && (filtered || count == 0)
                      ? '${products.length} found so far'
                      : '$count product${count == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (products.isEmpty && !partial)
              Container(
                height: 120,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F8F8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _line),
                ),
                child: Text(
                  searching
                      ? 'No matching products in this shop'
                      : selectedLabel == 'All'
                      ? 'No products yet'
                      : 'No products in $selectedLabel',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _muted),
                ),
              )
          ],
        ),
      );
      return SliverMainAxisGroup(slivers: [
        SliverToBoxAdapter(child: header),
        if (products.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: ShopProductGrid(
              count: products.length,
              onNext: partial && !filtered && !busy && !failed
                  ? controller.loadMoreProducts
                  : null,
              buildProduct: (_, index) {
                final product = products[index];
                return customerShopDetailProductCard(
                  product,
                  badgeLabel: _primaryDiscoveryLabel(product),
                );
              },
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 28),
            child: Center(
              child: failed
                  ? TextButton(
                      onPressed: controller.loadMoreProducts,
                      child: const Text('Retry loading products'),
                    )
                  : busy || (filtered && partial)
                      ? const CircularProgressIndicator()
                      : const SizedBox.shrink(),
            ),
          ),
        ),
      ]);
    });
  }

  Widget _customerCollectionStrip({
    required List<ShopCollectionModel> items,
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
        separatorBuilder: (_, __) => const SizedBox(width: 3),
        itemBuilder: (_, index) {
          if (includeAll && index == 0) {
            return _customerCollectionCircle(
              label: 'All',
              icon: Icons.apps_rounded,
              selected: selectedId.isEmpty,
              onTap: onAll ?? () {},
              size: size,
            );
          }

          final item = items[index - leadingCount];
          return _customerCollectionCircle(
            label: item.name,
            selected: selectedId == item.collectionId,
            onTap: () => onSelect(item.collectionId),
            size: size,
          );
        },
      ),
    );
  }

  Widget _customerCollectionCircle({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required double size,
    IconData? icon,
  }) {
    final cleanLabel = label.trim();
    final initial = cleanLabel.isEmpty
        ? '?'
        : cleanLabel.substring(0, 1).toUpperCase();

    return SizedBox(
      width: size + 22,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: selected ? _green : _text,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: _transition,
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? const Color(0xFFE7F7EF)
                      : const Color(0xFFF7F7F7),
                  border: Border.all(
                    color: selected ? _green : const Color(0xFFE2E2E2),
                    width: selected ? 2.5 : 1.4,
                  ),
                  boxShadow: selected
                      ? [
                    BoxShadow(
                      color: _green.withOpacity(.14),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                      : null,
                ),
                child: icon != null
                    ? Icon(icon, color: _green, size: size * .43)
                    : Text(
                  initial,
                  style: TextStyle(
                    color: selected ? _green : _text,
                    fontSize: size * .34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection(ShopModel shop) {
    final phone = (shop.shopPhone ?? '').trim();
    final email = (shop.email ?? '').trim();
    final address = _formatAddress(shop.address);

    final categories = (shop.shopCategories ?? const [])
        .map((item) {
      if (item is Map) {
        return (item['categoryName'] ?? item['name'] ?? '')
            .toString()
            .trim();
      }
      return item.toString().trim();
    })
        .where((name) => name.isNotEmpty)
        .toList();

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Shop Information',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: 18),
            _detailRow(
              Icons.category_outlined,
              'Categories',
              categories.join(', '),
            ),
          ],
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 16),
            _detailRow(
              Icons.phone_outlined,
              'Mobile',
              phone,
              onTap: controller.callShop,
            ),
          ],
          if (email.isNotEmpty) ...[
            const SizedBox(height: 16),
            _detailRow(
              Icons.email_outlined,
              'Email',
              email,
              onTap: controller.emailShop,
            ),
          ],
          const SizedBox(height: 16),
          _detailRow(
            Icons.location_on_outlined,
            'Address',
            address,
            onTap: address == 'Location not added'
                ? null
                : controller.openGoogleMaps,
          ),
          if ((shop.subCategory ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _detailRow(
              Icons.storefront_outlined,
              'Type',
              shop.subCategory!.trim(),
            ),
          ],
          if (shop.shopImages?.isNotEmpty ?? false) ...[
            const SizedBox(height: 26),
            _buildGalleryStrip(shop.shopImages!),
          ],
          if (shop.weeklyTiming != null && shop.weeklyTiming!.isNotEmpty) ...[
            const SizedBox(height: 26),
            const Text(
              'Business Hours',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _text,
              ),
            ),
            const SizedBox(height: 12),
            ..._timingRows(shop.weeklyTiming!),
          ],
        ],
      ),
    );
  }

  Widget _buildGalleryStrip(List<String> images) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Shop Gallery',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: _text,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, index) => ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 132,
                child: CachedNetworkImage(
                  imageUrl: images[index],
                  fit: BoxFit.cover,
                  placeholder: (_, __) =>
                      Container(color: const Color(0xFFF3F3F3)),
                  errorWidget: (_, __, ___) => Container(
                    color: const Color(0xFFF3F3F3),
                    alignment: Alignment.center,
                    child: const Icon(Icons.image_outlined, color: _muted),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewsSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 34, 20, 46),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF8F0),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.rate_review_outlined,
              size: 31,
              color: _green,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'No review yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Reviews for this shop will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
      IconData icon,
      String label,
      String value, {
        VoidCallback? onTap,
      }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _green),
          const SizedBox(width: 9),
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _text,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatAddress(Map<String, dynamic>? address) {
    if (address == null || address.isEmpty) return 'Location not added';

    final parts = [
      address['shopNo'],
      address['street'],
      address['area'],
      address['city'],
      address['state'],
      address['pincode'],
    ]
        .where((part) => part != null && part.toString().trim().isNotEmpty)
        .map((part) => part.toString().trim())
        .toList();

    return parts.isEmpty ? 'Location not added' : parts.join(', ');
  }

  List<Widget> _timingRows(Map<String, dynamic> weeklyTiming) {
    const order = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];

    final rows = <Widget>[];

    for (final day in order) {
      final raw = weeklyTiming[day];
      if (raw is! Map) continue;

      final isClosed = raw['isClosed'] == true;
      final openTime = raw['openTime']?.toString() ?? '';
      final closeTime = raw['closeTime']?.toString() ?? '';

      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SizedBox(
                width: 86,
                child: Text(
                  '${day[0].toUpperCase()}${day.substring(1)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _muted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  isClosed ? 'Closed' : '$openTime - $closeTime',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isClosed ? Colors.redAccent : _text,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return rows;
  }

  Widget _buildShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(height: 205, color: Colors.white),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Container(height: 120, color: Colors.white),
                const SizedBox(height: 18),
                Container(height: 46, color: Colors.white),
                const SizedBox(height: 24),
                Container(height: 220, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabsHeaderDelegate extends SliverPersistentHeaderDelegate {
  _TabsHeaderDelegate({required this.child, required this.height});

  final Widget child;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _TabsHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}

class _ShopPhotoHeader extends SliverPersistentHeaderDelegate {
  _ShopPhotoHeader({
    required this.strip,
    required this.manualSearchFraction,
    required this.searchRequested,
    required this.preview,
    required this.onSearch,
    required this.onPhotoTap,
    required this.status,
    required this.name,
    required this.address,
    required this.image,
    required this.openMap,
  });

  final Widget strip;
  final double manualSearchFraction;
  final bool searchRequested;
  final bool preview;
  final VoidCallback onSearch;
  final VoidCallback onPhotoTap;
  final Widget status;
  final String name;
  final String address;
  final String image;
  final VoidCallback openMap;

  static const _stripHeight = 60.0;
  static const _nameStripHeight = 62.0;
  static const _searchButtonWidth = 48.0;

  // Appearance of the compact search button on the name/address strip.
  static const _searchBoxColor = Colors.white;
  static const _searchIconColor = Color(0xFF202922);

  @override
  double get minExtent =>
      _nameStripHeight + _stripHeight * manualSearchFraction;

  @override
  double get maxExtent => 265;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    final collapse = (shrinkOffset / (maxExtent - minExtent))
        .clamp(0.0, 1.0)
        .toDouble();
    final expanded = 1.0 - collapse;

    // The search field stays at the top until the remaining header height
    // equals the combined height of the search and name/address strips.
    final transitionStart = maxExtent - _nameStripHeight - _stripHeight;
    final progress = ((shrinkOffset - transitionStart) / _stripHeight)
        .clamp(0.0, 1.0)
        .toDouble();

    final compactFraction = progress * (1.0 - manualSearchFraction);
    final stripFraction = 1.0 - compactFraction;
    final stripBottom = _stripHeight * stripFraction;

    const fallback = ColoredBox(
      color: Color(0xFFE8F1E9),
      child: Center(child: Icon(Icons.storefront_rounded, size: 62)),
    );

    return Material(
      color: const Color(0xFF202922),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: maxExtent,
            child: Opacity(
              opacity: expanded,
              child: image.isEmpty
                  ? fallback
                  : CachedNetworkImage(
                imageUrl: image,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
            ),
          ),
          if (collapse < 1)
            Semantics(
              button: true,
              label: 'View shop photo',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPhotoTap,
              ),
            ),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: preview ? 0 : 1),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            builder: (context, overlay, _) {
              final visibility = overlay + (1.0 - overlay) * collapse;
              final drift = (1.0 - visibility) * 8;
              final buttonOpacity = visibility * compactFraction;
              final fieldOpacity = visibility * stripFraction;
              final compactButtonEnabled = buttonOpacity >= .5;

              return Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    child: Opacity(
                      opacity: overlay * expanded,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xDA000000)],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Shop status stays in the photo's upper-right corner.
                  Positioned(
                    top: stripBottom + 8 - collapse * 10 - drift,
                    right: 12,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: expanded * visibility,
                        child: status,
                      ),
                    ),
                  ),

                  // One name/address block travels into the pinned header.
                  Positioned(
                    left: 16 + 40 * compactFraction,
                    right: 12 + _searchButtonWidth * compactFraction,
                    bottom: 8 + 6 * expanded - drift,
                    child: IgnorePointer(
                      ignoring: visibility < .05,
                      child: Opacity(
                        opacity: visibility,
                        child: SizedBox(
                          height: 46 + 48 * expanded,
                          child: LayoutBuilder(
                            builder: (context, bounds) {
                              return FittedBox(
                                alignment: Alignment.bottomLeft,
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: bounds.maxWidth,
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IgnorePointer(
                                        child: Text(
                                          name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 17 + 6 * expanded,
                                            height: 1.12,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: address == 'Location not added'
                                            ? null
                                            : openMap,
                                        child: Text(
                                          address,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12 + 2 * expanded,
                                            height: 1.2,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  Positioned(
                    left: 4,
                    bottom: 7 + 6 * expanded - drift,
                    child: ExcludeFocus(
                      excluding: !compactButtonEnabled,
                      child: IgnorePointer(
                        ignoring: !compactButtonEnabled,
                        child: Opacity(
                          opacity: buttonOpacity,
                          child: BackButton(
                            color: Colors.white,
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // The opacity wraps the entire white rectangle, so the box
                  // and magnifier are both invisible when the shop opens.
                  Positioned(
                    right: 0,
                    bottom: -drift,
                    width: _searchButtonWidth,
                    height: _nameStripHeight,
                    child: ExcludeFocus(
                      excluding: !compactButtonEnabled,
                      child: IgnorePointer(
                        ignoring: !compactButtonEnabled,
                        child: ExcludeSemantics(
                          excluding: !compactButtonEnabled,
                          child: Opacity(
                            opacity: buttonOpacity,
                            child: Material(
                              color: Colors.black12,
                              child: IconButton(
                                tooltip: 'Search in this shop',
                                color: Colors.white,
                                style: IconButton.styleFrom(
                                  shape: const RoundedRectangleBorder(),
                                ),
                                icon: const Icon(Icons.search_rounded),
                                onPressed: onSearch,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // The same scroll progress slides out the top search field
                  // and fades in the compact button.
                  Positioned(
                    top: stripBottom - _stripHeight - drift,
                    left: 0,
                    right: 0,
                    height: _stripHeight,
                    child: IgnorePointer(
                      ignoring: fieldOpacity < .05,
                      child: ExcludeFocus(
                        excluding: !searchRequested && fieldOpacity < .05,
                        child: Opacity(
                          opacity: fieldOpacity,
                          child: strip,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _ShopPhotoHeader old) {
    return strip != old.strip ||
        manualSearchFraction != old.manualSearchFraction ||
        searchRequested != old.searchRequested ||
        preview != old.preview ||
        onSearch != old.onSearch ||
        onPhotoTap != old.onPhotoTap ||
        status != old.status ||
        name != old.name ||
        address != old.address ||
        image != old.image ||
        openMap != old.openMap;
  }
}