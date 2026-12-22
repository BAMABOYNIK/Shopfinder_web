import 'package:shopfinder/app/config/app_branding.dart';
/*import 'package:auto_size_text/auto_size_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';

class ProductCardCompact extends StatelessWidget {
  final ProductModel product;

  const ProductCardCompact({super.key, required this.product});

  int _calculateDiscountPercentage() {
    final sellingPrice =
        product.generalAttributes?['sellingPrice'] as num? ?? 0;
    final mrp = product.generalAttributes?['mrp'] as num? ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final discountPercentage = _calculateDiscountPercentage();
    final sellingPrice = product.generalAttributes?['sellingPrice'] ?? 0;
    final mrp = product.generalAttributes?['mrp'] ?? 0;
    final brand = product.generalAttributes?["brand"] ?? 'Brand';
    final productName = product.productName ?? 'Unnamed Product';

    return GestureDetector(
      onTap: () {
        Get.toNamed(
          AppRoutes.customerProductDetailsScreen,
          arguments: product,
          preventDuplicates: false,
        );
      },
      child: Container(
        width: 150,
        height: 160,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Image - Takes ~60% height
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.lightPrimary,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    padding: const EdgeInsets.all(5.0),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(10),
                        bottom: Radius.circular(10),
                      ),
                      child: CachedNetworkImage(
                        imageUrl: product.mainImage ?? '',
                        width: double.infinity,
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
                  // Premium Badge
                  if (product.isPremium)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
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
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star, size: 12, color: Colors.white),
                          ],
                        ),
                      ),
                    ),

                  // Stock Status Badge
                  Positioned(
                    top: 8,
                    right: 8,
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
                            color: (product.generalAttributes?['inStock'] ==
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
                ],
              ),
            ),

            // Text + Price Section
          /*  Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  10,
                  0,
                  0,
                  0,
                ), // Reduced bottom padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 5),

                    // Auto-adjusting Product Name (critical fix)
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: AutoSizeText(
                        productName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        minFontSize: 14,
                        // Minimum font size (optional, prevent too tiny)
                        overflow: TextOverflow.ellipsis,
                        stepGranularity: 1, // Fine control over size steps
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Brand + Verified Badge (fixed position)
                    Row(
                      children: [
                        Text(
                          (brand.toString().isNotEmpty) ? brand : AppBranding.name,
                          style: TextStyle(
                            fontSize: (brand.toString().isNotEmpty) ? 12 : 10,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.verified,
                          size: 14,
                          color:
                              (brand.toString().isNotEmpty)
                                  ? Colors.blue[600]
                                  : Colors.grey,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Price + Add Button Row
                    Row(
                      crossAxisAlignment:
                          (discountPercentage > 0)
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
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
                              if (discountPercentage > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Row(
                                    children: [
                                      Text(
                                        '₹$mrp',
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 12,

                                          color: Colors.grey,
                                          decoration:
                                              TextDecoration.lineThrough,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$discountPercentage% off',
                                        maxLines: 1,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.green,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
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
            ),*/
            // Text + Price Section
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  10,
                  2,
                  8,
                  2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Name
                    AutoSizeText(
                      productName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      minFontSize: 13,
                      overflow: TextOverflow.ellipsis,
                      stepGranularity: 1,
                    ),

                    const SizedBox(height: 2),

                    // Brand - show only when brand is actually provided
                    if (brand.toString().trim().isNotEmpty &&
                        brand.toString().trim().toLowerCase() != 'brand')
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              brand.toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w500,
                                height: 1.1,
                              ),
                            ),
                          ),

                          const SizedBox(width: 3),

                          Icon(
                            Icons.verified,
                            size: 12,
                            color: Colors.blue[600],
                          ),
                        ],
                      ),

                    if (brand.toString().trim().isNotEmpty &&
                        brand.toString().trim().toLowerCase() != 'brand')
                      const SizedBox(height: 2),

                    // Original Price
                    if (discountPercentage > 0)
                      Text(
                        '₹$mrp',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          height: 1.0,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),

                    if (discountPercentage > 0)
                      const SizedBox(height: 1),

                    // Selling Price + Discount Percentage
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '₹$sellingPrice',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            height: 1.0,
                          ),
                        ),

                        if (discountPercentage > 0) ...[
                          const SizedBox(width: 5),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              '$discountPercentage% off',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.green,
                                fontWeight: FontWeight.w600,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ],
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
  }
}
*/

import 'package:auto_size_text/auto_size_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/product_video_preview_button.dart';
import 'wishlist_heart_button.dart';

class ProductCardCompact extends StatelessWidget {
  final ProductModel product;

  const ProductCardCompact({
    super.key,
    required this.product,
  });

  int _calculateDiscountPercentage() {
    final sellingPrice =
        product.generalAttributes?['sellingPrice'] as num? ?? 0;

    final mrp =
        product.generalAttributes?['mrp'] as num? ?? 0;

    if (mrp > 0 && sellingPrice > 0 && mrp > sellingPrice) {
      return (((mrp - sellingPrice) / mrp) * 100).round();
    }

    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final discountPercentage = _calculateDiscountPercentage();

    final sellingPrice =
        product.generalAttributes?['sellingPrice'] ?? 0;

    final mrp =
        product.generalAttributes?['mrp'] ?? 0;

    // No fallback "Shop Finder" / "Brand"
    final brand =
        product.generalAttributes?['brand']?.toString().trim() ?? '';

    final productName =
        product.productName ?? 'Unnamed Product';

    final bool hasBrand = brand.isNotEmpty;

    final bool hasDiscount =
        discountPercentage > 0;

    final bool inStock =
        product.generalAttributes?['inStock'] == true;

    return GestureDetector(
      onTap: () {
        Get.toNamed(
          AppRoutes.customerProductDetailsScreen,
          arguments: product,
          preventDuplicates: false,
        );
      },

      child: Container(
        width: 150,
        height: 190,
        margin: const EdgeInsets.only(right: 12),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ==================================================
            // PRODUCT IMAGE
            // Takes all remaining vertical space
            // ==================================================
            Expanded(
              child: Stack(
                children: [

                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.white,//lightPrimary,

                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(15),
                        ),
                      ),

                      padding: const EdgeInsets.all(6),

                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),

                        child: CachedNetworkImage(
                          imageUrl: product.mainImage ?? '',

                          width: double.infinity,
                          height: double.infinity,

                          // Keep full product visible
                          fit: BoxFit.contain,

                          placeholder: (_, __) {
                            return Container(
                              color: Colors.grey.shade100,
                              alignment: Alignment.center,

                              child: Icon(
                                Icons.image_outlined,
                                color: Colors.grey.shade400,
                                size: 32,
                              ),
                            );
                          },

                          errorWidget: (_, __, ___) {
                            return Container(
                              color: Colors.grey.shade100,
                              alignment: Alignment.center,

                              child: Icon(
                                Icons.broken_image_outlined,
                                color: Colors.grey.shade400,
                                size: 32,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                  // ==================================================
                  // PREMIUM
                  // ==================================================
                  if (product.isPremium)
                    Positioned(
                      top: 8,
                      left: 8,

                      child: Container(
                        width: 22,
                        height: 22,

                        alignment: Alignment.center,

                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,

                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 4,
                            ),
                          ],
                        ),

                        child: Icon(
                          Icons.star,
                          size: 14,
                          color: Colors.amber.shade600,
                        ),
                      ),
                    ),

                  if (product.hasVideo)
                    Positioned(
                      top: 8, right: 8,
                      child: ProductVideoPreviewButton(product: product),
                    ),

                  // ==================================================
                  // STOCK BADGE
                  // ==================================================
                  Positioned(
                    top: product.hasVideo ? 40.0 : 8.0,
                    right: 8,

                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),

                      decoration: BoxDecoration(
                        color: inStock
                            ? Colors.green.shade500
                            : Colors.red.shade500,

                        borderRadius: BorderRadius.circular(12),
                      ),

                      child: Text(
                        inStock
                            ? 'In Stock'
                            : 'Out',

                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: WishlistHeartButton(
                      product: product,
                    ),
                  ),
                ],
              ),
            ),

            // ==================================================
            // PRODUCT DETAILS
            // Fixed content height
            // Image automatically consumes everything remaining
            // ==================================================
            Container(
              width: double.infinity,

              padding: const EdgeInsets.fromLTRB(
                10,
                8,
                8,
                9,
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                mainAxisSize: MainAxisSize.min,

                children: [

                  // ==================================================
                  // PRODUCT NAME
                  // Slightly larger than selling price
                  // ==================================================
                  AutoSizeText(
                    productName,

                    maxLines: 1,
                    minFontSize: 13,
                    stepGranularity: 1,

                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                      height: 1.1,
                    ),
                  ),

                  if (product.description != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      product.description!,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.1,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),

                  // ==================================================
                  // BRAND
                  // Completely hidden if no brand
                  // ==================================================
                  if (hasBrand) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        Flexible(
                          child: Text(
                            brand,

                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,

                            style: TextStyle(
                              fontSize: 11,
                              height: 1.1,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),

                        const SizedBox(width: 3),

                        Icon(
                          Icons.verified,
                          size: 12,
                          color: Colors.blue.shade600,
                        ),
                      ],
                    ),

                    // 1.5x spacing
                    const SizedBox(height: 3),
                  ],

                  // ==================================================
                  // ORIGINAL PRICE / MRP
                  // ==================================================
                  if (hasDiscount) ...[
                    Text(
                      '₹$mrp',

                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: TextStyle(
                        fontSize: 11,
                        height: 1,
                        color: Colors.grey.shade500,
                        decoration:
                        TextDecoration.lineThrough,
                      ),
                    ),

                    // 1.5x spacing
                    const SizedBox(height: 3),
                  ],

                  // ==================================================
                  // SELLING PRICE + DISCOUNT
                  // ==================================================
                  Row(
                    crossAxisAlignment:
                    CrossAxisAlignment.center,

                    children: [

                      // Selling price
                      Text(
                        '₹$sellingPrice',

                        maxLines: 1,

                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,//black87,
                          height: 1,
                        ),
                      ),

                      // Discount beside selling price
                      if (hasDiscount) ...[
                        const SizedBox(width: 7),

                        Container(
                          padding:
                          const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),

                          decoration: BoxDecoration(
                            color:
                            Colors.green.withOpacity(0.10),

                            borderRadius:
                            BorderRadius.circular(5),
                          ),

                          child: Text(
                            '$discountPercentage% off',

                            style: TextStyle(
                              fontSize: 10,
                              height: 1,
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}