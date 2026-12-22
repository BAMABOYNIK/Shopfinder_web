import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../data/models/product_model.dart';
import '../../../../routes/app_routes.dart';
import '../../../../widgets/product_video_preview_button.dart';
import '../../customer_widgets/wishlist_heart_button.dart';

Widget customerShopDetailProductCard(
    ProductModel product, {
      String? badgeLabel,
    }) {
  return GestureDetector(
    onTap: () {
      Get.toNamed(
        AppRoutes.customerProductDetailsScreen,
        arguments: product,
      );
    },
    child: Column(
      children: [

        // ============================================
        // UPPER WHITE BOX - PRODUCT IMAGE
        // ============================================

        Expanded(
          flex: 7,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: const Color(0xFFE8E8E8),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Stack(
              children: [

                // ============================================
                // MAIN PRODUCT IMAGE
                // ============================================

                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: CachedNetworkImage(
                        imageUrl: product.mainImage ?? '',
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.contain,

                        placeholder: (_, __) {
                          return Container(
                            color: Colors.white,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.image_outlined,
                              color: Colors.grey.shade300,
                              size: 26,
                            ),
                          );
                        },

                        errorWidget: (_, __, ___) {
                          return Container(
                            color: Colors.white,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Colors.grey.shade300,
                              size: 26,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // ============================================
                // VIDEO PREVIEW
                // ============================================

                if (product.hasVideo)
                  Positioned(
                    top: 7,
                    right: 7,
                    child: ProductVideoPreviewButton(
                      product: product,
                    ),
                  ),

                // ============================================
                // WISHLIST BUTTON
                // ============================================

                Positioned(
                  right: 5,
                  bottom: 5,
                  child: WishlistHeartButton(
                    product: product,
                    size: 29,
                  ),
                ),

                // ============================================
                // OPTIONAL PRODUCT BADGE
                // ============================================

                if (badgeLabel != null &&
                    badgeLabel.trim().isNotEmpty)
                  Positioned(
                    left: 7,
                    top: 7,
                    right: product.hasVideo ? 40 : 7,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 118,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF08A85A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star,
                              size: 9,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                badgeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                    ),
                  ),
              ],
            ),
          ),
        ),

        // ============================================
        // LOWER WHITE BOX - PRODUCT DETAILS
        // ============================================

        Expanded(
          flex: 3,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: const Color(0xFFE8E8E8),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.only(
                left: 7,
                right: 5,
                top: 3,
                bottom: 3,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ============================================
                  // PRODUCT NAME
                  // ============================================

                  Text(
                    product.productName ?? 'Unnamed Product',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF666666),
                      height: 1.05,
                      letterSpacing: 0,
                    ),
                  ),

                  if (product.description != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      product.description!,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: Color(0xFF888888),
                        height: 1.1,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),

                  // ============================================
                  // PRODUCT SELLING PRICE
                  // ============================================

                  Text(
                    '₹${product.generalAttributes?['sellingPrice'] ?? '0'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF202020),
                      height: 1.0,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}