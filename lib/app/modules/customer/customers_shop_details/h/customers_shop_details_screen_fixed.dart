import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../../data/models/shop_model.dart';
import '../customers_shop_details_controller.dart';
import '../../../../data/models/product_model.dart';
import '../../customer_widgets/wishlist_heart_button.dart';

class CustomersShopDetailsScreen extends StatelessWidget {
  CustomersShopDetailsScreen({super.key});

  final controller = Get.find<CustomersShopDetailsController>();

  static const _green = Color(0xFF08A85A);
  static const _text = Color(0xFF171717);
  static const _muted = Color(0xFF666666);
  static const _line = Color(0xFFEDEDED);
  static const _pageBg = Color(0xFFFCFCFC);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      body: Obx(() {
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
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(child: _buildTabs()),
              SliverToBoxAdapter(child: _buildAboutSection()),
              SliverToBoxAdapter(child: _buildProductsHeader()),
              SliverToBoxAdapter(child: _buildProducts(shop)),
              const SliverToBoxAdapter(child: SizedBox(height: 44)),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildTopSection(BuildContext context, ShopModel shop) {
    final heroImage = controller.banners.isNotEmpty
        ? controller.banners.first.toString()
        : (shop.shopLogo ?? '');

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                width: double.infinity,
                height: 178,
                child: CachedNetworkImage(
                  imageUrl: heroImage,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: const Color(0xFFE8F1E9)),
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
                left: 18,
                top: 18,
                child: _topRoundButton(
                  icon: Icons.home_rounded,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ),
              Positioned(
                right: 18,
                top: 18,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _topRoundButton(
                      icon: Icons.search_rounded,
                      onTap: () => controller.isSearchOpen.value = true,
                    ),
                    Positioned(
                      right: 2,
                      top: 1,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE53935),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 20,
                bottom: -49,
                child: Container(
                  width: 94,
                  height: 94,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.10),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: CachedNetworkImage(
                      imageUrl: shop.shopLogo ?? '',
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: const Color(0xFFF1F1F1)),
                      errorWidget: (_, __, ___) => Container(
                        color: const Color(0xFFE9F6EE),
                        child: const Icon(Icons.store, color: _green, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 58),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 136),
            child: Text(
              shop.shopName ?? 'Green Mart',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: _text,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 136, right: 18),
            child: Text(
              shop.subCategory ?? 'Groceries & More',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _muted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 136, right: 18),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFFFB31A), size: 17),
                const SizedBox(width: 3),
                const Text(
                  '4.6 (120)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _muted,
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(color: _green, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 7, color: Colors.white),
                ),
                const SizedBox(width: 5),
                const Text(
                  'Open Now',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _green,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(child: _followButton()),
                const SizedBox(width: 12),
                _actionButton(Icons.phone_outlined, () {}),
                const SizedBox(width: 12),
                _actionButton(Icons.link_rounded, () {}),
                const SizedBox(width: 12),
                _actionButton(Icons.chat_bubble_outline_rounded, () {}),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _topRoundButton({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white.withOpacity(.92),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 38,
          height: 38,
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
            backgroundColor: _green,
            disabledBackgroundColor: _green.withOpacity(.55),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(
                  following ? 'Following' : 'Follow',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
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
          _tab('Products', true),
          _tab('About', false),
          _tab('Reviews', false),
        ],
      ),
    );
  }

  Widget _tab(String label, bool selected) {
    return Expanded(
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
    );
  }

  Widget _buildAboutSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About Shop',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _text),
          ),
          SizedBox(height: 12),
          Text(
            'Your neighborhood store for fresh groceries\nand daily essentials.',
            style: TextStyle(fontSize: 13, height: 1.55, fontWeight: FontWeight.w500, color: _muted),
          ),
          SizedBox(height: 24),
          Text(
            'Location',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _text),
          ),
          SizedBox(height: 10),
          Text(
            'Sector 16, Noida, Uttar Pradesh',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(22, 18, 20, 14),
      child: Row(
        children: [
          const Text(
            'All Products',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _text),
          ),
          const Spacer(),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: _green,
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () {},
            child: const Text(
              'View All',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProducts(ShopModel shop) {
    return Obx(() {
      final products = controller.recentProducts
          .where((p) => p.isDeleted != true)
          .toList();

      if (products.isEmpty) {
        return Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
          child: Container(
            height: 120,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _line),
            ),
            child: const Text('No products yet', style: TextStyle(color: _muted)),
          ),
        );
      }

      final visible = products.take(4).toList();
      return Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visible.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .92,
          ),
          itemBuilder: (_, index) => _productCard(visible[index]),
        ),
      );
    });
  }

  Widget _productCard(ProductModel  product) {
    return InkWell(
      onTap: () => Get.toNamed(
        AppRoutes.customerProductDetailsScreen,
        arguments: product,
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE9E9E9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.035),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',
                          fit: BoxFit.contain,
                          placeholder: (_, __) =>
                              Container(
                                color: const Color(0xFFF7F7F7),
                              ),
                          errorWidget: (_, __, ___) =>
                          const Center(
                            child: Icon(
                              Icons.image_outlined,
                              size: 38,
                              color: Color(0xFFCFCFCF),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Wishlist heart
                    Positioned(
                      right: 7,
                      bottom: 7,
                      child: WishlistHeartButton(
                        product: product,
                      ),
                    ),
                  ],
                ),
              ),
              if ((product.productName ?? '').toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(11, 0, 11, 9),
                  child: Text(
                    product.productName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _text,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Container(height: 178, color: Colors.white),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Container(height: 95, color: Colors.white),
                const SizedBox(height: 18),
                Container(height: 46, color: Colors.white),
                const SizedBox(height: 24),
                Container(height: 220, color: Colors.white),
                const SizedBox(height: 20),
                Container(height: 180, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
