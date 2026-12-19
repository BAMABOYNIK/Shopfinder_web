import 'package:shopfinder/app/data/services/shop_hours.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:shopfinder/app/modules/customer/customer_dashboard/widgets/shopcard_productcard.dart';
import 'package:shopfinder/widgets/project_images.dart';

import '../../../../data/models/product_model.dart';
import '../../../../data/models/shop_model.dart';
import '../../../../routes/app_routes.dart';
import '../../../../utils/app_colors.dart';
import '../../../../widgets/insight_gallery.dart';

Widget  buildShopCard(ShopModel shop, List<ProductModel> products) {
  final open=openAt(shop.isOpen,shop.weeklyTiming);
  final insights = shop.visibleInsightImages;
  final mode = shop.shopCardContentMode?.toLowerCase();
  final showInsights =
      insights.isNotEmpty && (mode == 'insights' || products.isEmpty);

  return GestureDetector(
    onTap: () {
      Get.toNamed(
        AppRoutes.customersShopDetails,
        arguments: shop,//{'shopId': shop.shopId}, // Pass shopId here
      );
    },
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 0.25, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(
          width: 2,
          color: AppColors.success.withOpacity(0.7),
        ),
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Shop Header
          Container(
            decoration: BoxDecoration(
              color: Colors.blueGrey.withOpacity(0.1),

              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.success.withOpacity(0.2),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image(
                        image: CachedNetworkImageProvider(shop.shopLogo!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,

                        // 1. While the image is loading → show your asset logo
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) {
                            return child; // Image finished loading → show it
                          }

                          // Show asset logo during loading
                          return Center(
                            child: Image.asset(
                              ProjectImages.logo,
                              // ← Change to your actual logo path
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.contain,
                            ),
                          );
                        },

                        // 2. If loading fails (error, broken URL, network issue, etc.) → show asset logo
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Image.asset(
                              ProjectImages.logo,
                              // ← Same asset logo as fallback
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.contain,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shop.shopName?.toString() ?? 'Shop Name',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),

                        if (shop.subCategory!.isNotEmpty)
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 12,
                                color: Colors.grey[500],
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  shop.subCategory!.trim() ?? '-',
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                "${shop.address!["shopNo"]},${shop.address!["area"]},${shop.address!["city"]},${shop.address!["pincode"]}"
                                    .toUpperCase()
                                    .trim(),
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 12,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                      open
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                        open
                            ? Colors.green.shade200
                            : Colors.red.shade200,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color:
                            open
                                ? Colors.green
                                : Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          open ? 'Open' : 'Closed',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color:
                            open
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(
            color: AppColors.success.withOpacity(0.3),
            thickness: 2,
            height: 2,
            // indent: 5,
            // endIndent: 5,
          ),
          // Banner Carousel
          if (shop.banners != null && shop.banners!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Column(
                children: [
                 // SizedBox(height: 10),
                 /* Align(
                    alignment: Alignment.centerLeft,
                    child: const Text(
                      'Special Offers',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),*/
                  SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _buildBannerCarousel(shop.banners!),
                  ),
                ],
              ),
            ),

          // Insight photos or products. The shopkeeper chooses the shop-card
          // content mode; if a shop has no products, Insights automatically
          // fill the space so the card never becomes unnecessarily empty.
          if (showInsights)
            InsightGalleryStrip(
              images: insights,
              title: 'Inside this place',
              height: 150,
              itemWidth: 220,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),

          // Products Section
          if (!showInsights && products.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Popular Products',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 150,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final product = products[index];
                        return buildProductCard(product);
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
// Banner Carousel
Widget _buildBannerCarousel(List<dynamic> banners) {
  return CarouselSlider.builder(
    itemCount: banners.length,
    itemBuilder: (context, index, realIndex) {
      final url = banners[index].toString();
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border:  Border.all(
            color: Colors.grey.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10), // same radius as container

          child: Image(
            image: CachedNetworkImageProvider(url),
            fit: BoxFit.cover,
            // ── Placeholder while loading ───────────────────────────────
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) {
                return child; // Image loaded → show it
              }

              return Center(
                child: Image.asset(
                  ProjectImages.logo, // ← Change to your logo path

                  fit: BoxFit.cover,
                  opacity: const AlwaysStoppedAnimation(0.6), // subtle look
                ),
              );
            },
            errorBuilder:
                (_, __, ___) => Container(
              color: Colors.grey[200],
              child: Icon(
                Icons.broken_image,
                size: 50,
                color: Colors.grey[400],
              ),
            ),
          ),
        ),
      );
    },
    options: CarouselOptions(
      padEnds: true,
      height: 120,
      viewportFraction: 0.80,
      enlargeCenterPage: true,
      enlargeFactor: 0.30,
      initialPage: 0,

      autoPlay: banners.length > 1,
      autoPlayInterval: const Duration(seconds: 3),
      autoPlayCurve: Curves.easeOut,
      scrollPhysics: const BouncingScrollPhysics(),
    ),
  );
}