import 'package:shopfinder/app/widgets/stable_network_image.dart';
// Product Card Widget

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';

import '../../../../data/models/product_model.dart';
import '../../../../routes/app_routes.dart';
import '../../../../utils/app_colors.dart';
import '../../../../widgets/product_video_preview_button.dart';
import '../../customer_widgets/wishlist_heart_button.dart';

/*Widget buildProductCard(ProductModel product) {
  return GestureDetector(
    onTap: () {
      Get.toNamed(AppRoutes.customerProductDetailsScreen, arguments: product);
    },
    child: Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                        memCacheWidth: 640,
                        fit: BoxFit.cover,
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
                          horizontal: 2,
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
                            Icon(Icons.star, size: 8, color: Colors.white),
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
                            color: (product.generalAttributes?['inStock'] ==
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
                          fontSize: 5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              flex: 3,

              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.lightPrimary,
                  borderRadius: BorderRadius.only(
                    bottomRight: Radius.circular(10),
                    bottomLeft: Radius.circular(10),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(13, 5, 5, 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Product Name
                      Flexible(

                          child: Text(
                            product.productName ?? 'Unnamed Product',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                              height: 1.3,
                            ),
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),

                      ),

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
                                fontSize: 13,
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
  );
}
*/
Widget buildProductCard(ProductModel product) {
  return GestureDetector(
    onTap: () {
      Get.toNamed(
        AppRoutes.customerProductDetailsScreen,
        arguments: product,
      );
    },
    child: Container(
      width: 100, // KEEP PREVIOUS CARD WIDTH
      margin: const EdgeInsets.only(right: 8),

      child: Column(
        children: [

          // ============================================================
          // UPPER WHITE BOX - PRODUCT IMAGE
          // ============================================================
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

              child: Stack(children: [
                Positioned.fill(child: ClipRRect(
                borderRadius: BorderRadius.circular(13),

                child: Padding(
                  padding: const EdgeInsets.all(5),

                  child: CachedNetworkImage(
                    imageUrl: product.mainImage ?? '',
                    memCacheWidth: 640,

                    width: double.infinity,
                    height: double.infinity,

                    // Reference card shows complete product image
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
                )),
                if (product.hasVideo)
                  Positioned(top: 7, right: 7,
                    child: ProductVideoPreviewButton(product: product)),

                Positioned(
                  right: 5,
                  bottom: 5,
                  child: WishlistHeartButton(
                    product: product,
                    size: 29,
                  ),
                ),
              ]),
            ),
          ),

          // Very small gap:
          // makes it look like TWO separate boxes


          // ============================================================
          // LOWER WHITE BOX - NAME + PRICE
          // ============================================================
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,

              decoration: BoxDecoration(
                color: Colors.white,

                borderRadius: BorderRadius.circular(5),

                border: Border.all(
                  color: const Color(0xFFE8E8E8),
                  width: 0,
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

                    // ================================================
                    // PRODUCT NAME
                    // slim / light gray like screenshot
                    // ================================================
                    Text(
                      product.productName ?? 'Unnamed Product',

                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 10.5,

                        // Slim text
                        fontWeight: FontWeight.w400,

                        color: Color(0xFF666666),

                        height: 1.05,
                        letterSpacing: 0,
                      ),
                    ),

                    const SizedBox(height: 2),

                    // ================================================
                    // PRICE
                    // strong / black / bold like screenshot
                    // ================================================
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
    ),
  );
}
