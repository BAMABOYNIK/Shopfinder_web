/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../routes/app_routes.dart';
import '../../../data/services/customer_engagement_service.dart';

class ProductCardV2 extends StatefulWidget {
  final ProductModel product;
  final ShopModel? shop;
  final double? distanceKm;

  const ProductCardV2({
    super.key,
    required this.product,
    this.shop,
    this.distanceKm,
  });

  @override
  State<ProductCardV2> createState() => _ProductCardV2State();
}

class _ProductCardV2State extends State<ProductCardV2> {
  final _engagement = CustomerEngagementService.instance;
  bool _wishlisted = false;

  @override
  void initState() {
    super.initState();
    _engagement.isWishlisted(widget.product.productId).then((v) { if (mounted) setState(() => _wishlisted = v); });
  }

  ProductModel get product => widget.product;
  ShopModel? get shop => widget.shop;
  double? get distanceKm => widget.distanceKm;

  num _number(String key) {
    final value = product.generalAttributes?[key];
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final sellingPrice = _number('sellingPrice');
    final mrp = _number('mrp');
    final discount = mrp > sellingPrice && mrp > 0
        ? (((mrp - sellingPrice) / mrp) * 100).round()
        : 0;
    final inStock = product.generalAttributes?['inStock'] != false;
    final shopName = shop?.shopName?.trim();

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Get.toNamed(
        AppRoutes.customerProductDetailsScreen,
        arguments: product,
        preventDuplicates: false,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            SizedBox(
              width: 88,
              height: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: product.mainImage ?? '',
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: Colors.grey.shade100,
                      child: const Icon(Icons.image_outlined),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: Colors.grey.shade100,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                  if (discount > 0)
                    Positioned(
                      left: 5,
                      top: 5,
                      child: _Badge('$discount% OFF', Colors.green.shade700),
                    ),
                  if (product.isSpecialItem == true)
                    Positioned(
                      right: 5,
                      top: 5,
                      child: _Badge('★', Colors.amber.shade700),
                    ),
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Material(
                      color: Colors.white.withOpacity(.92),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () async {
                          try {
                            await _engagement.toggleWishlist(product);
                            if (mounted) setState(() => _wishlisted = !_wishlisted);
                          } catch (e) {
                            Get.snackbar('Wishlist', e.toString(), snackPosition: SnackPosition.BOTTOM);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(_wishlisted ? Icons.favorite : Icons.favorite_border, size: 16, color: _wishlisted ? Colors.red : Colors.black54),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 7, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      product.productName ?? 'Unnamed product',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '₹$sellingPrice',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (discount > 0) ...[
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '₹$mrp',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (shopName != null && shopName.isNotEmpty)
                      Text(
                        shopName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9, color: Colors.grey.shade700),
                      ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (distanceKm != null && distanceKm! < 9998) ...[
                          const Icon(Icons.location_on_outlined, size: 10),
                          Text(
                            '${distanceKm!.toStringAsFixed(distanceKm! < 10 ? 1 : 0)} km',
                            style: const TextStyle(fontSize: 8),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: inStock ? Colors.green : Colors.red,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            inStock ? 'In stock' : 'Out',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 8),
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
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;

  const _Badge(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 7,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}*/

/// New card
/*import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../routes/app_routes.dart';
import '../../../data/services/customer_engagement_service.dart';

class ProductCardV2 extends StatefulWidget {
  final ProductModel product;
  final ShopModel? shop;
  final double? distanceKm;

  const ProductCardV2({
    super.key,
    required this.product,
    this.shop,
    this.distanceKm,
  });

  @override
  State<ProductCardV2> createState() => _ProductCardV2State();
}

class _ProductCardV2State extends State<ProductCardV2> {
  final CustomerEngagementService _engagement =
      CustomerEngagementService.instance;

  bool _wishlisted = false;
  bool _wishlistLoading = false;

  ProductModel get product => widget.product;
  ShopModel? get shop => widget.shop;
  double? get distanceKm => widget.distanceKm;

  @override
  void initState() {
    super.initState();

    _engagement.isWishlisted(product.productId).then((value) {
      if (!mounted) return;

      setState(() {
        _wishlisted = value;
      });
    });
  }

  num _number(String key) {
    final value = product.generalAttributes?[key];

    if (value is num) {
      return value;
    }

    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _text(String key) {
    final value = product.generalAttributes?[key];

    if (value == null) {
      return '';
    }

    return value.toString().trim();
  }

  String _formatPrice(num price) {
    if (price == price.roundToDouble()) {
      return price.toInt().toString();
    }

    return price.toStringAsFixed(2);
  }

  Future<void> _toggleWishlist() async {
    if (_wishlistLoading) return;

    setState(() {
      _wishlistLoading = true;
    });

    try {
      await _engagement.toggleWishlist(product);

      if (!mounted) return;

      setState(() {
        _wishlisted = !_wishlisted;
      });
    } catch (e) {
      Get.snackbar(
        'Wishlist',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) {
        setState(() {
          _wishlistLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sellingPrice = _number('sellingPrice');
    final mrp = _number('mrp');

    final int discount = mrp > sellingPrice && mrp > 0
        ? (((mrp - sellingPrice) / mrp) * 100).round()
        : 0;

    final bool inStock =
        product.generalAttributes?['inStock'] != false;

    final String brand = _text('brand').isNotEmpty
        ? _text('brand')
        : _text('brandName').isNotEmpty
        ? _text('brandName')
        : '';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Get.toNamed(
            AppRoutes.customerProductDetailsScreen,
            arguments: product,
            preventDuplicates: false,
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE8EBF0),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.055),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // ============================================================
              // TOP AREA
              // IMAGE + SIDE DETAILS
              // ============================================================

              Expanded(
                flex: 72,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ======================================================
                    // IMAGE AREA
                    // ======================================================

                    Expanded(
                      flex: 65,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CachedNetworkImage(
                            imageUrl: product.mainImage ?? '',
                            fit: BoxFit.cover,
                            placeholder: (_, __) {
                              return Container(
                                color: const Color(0xFFF4F6F8),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 30,
                                  color: Colors.grey.shade400,
                                ),
                              );
                            },
                            errorWidget: (_, __, ___) {
                              return Container(
                                color: const Color(0xFFF4F6F8),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 30,
                                  color: Colors.grey.shade400,
                                ),
                              );
                            },
                          ),

                          // Special item marker
                          if (product.isSpecialItem == true)
                            Positioned(
                              left: 7,
                              top: 7,
                              child: Container(
                                width: 25,
                                height: 25,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(.93),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                      Colors.black.withOpacity(.08),
                                      blurRadius: 5,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.star_rounded,
                                  size: 17,
                                  color: Colors.amber,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    Container(
                      width: 1,
                      color: const Color(0xFFEEF0F3),
                    ),

                    // ======================================================
                    // RIGHT SIDE COLUMN
                    // STOCK / DISCOUNT / PRICE / MRP / DISTANCE
                    // ======================================================

                    Expanded(
                      flex: 35,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          9,
                          8,
                          7,
                          7,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ==============================================
                            // STOCK
                            // ==============================================

                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: inStock
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    inStock
                                        ? 'In Stock'
                                        : 'Out of Stock',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 8,
                                      height: 1,
                                      fontWeight: FontWeight.w700,
                                      color: inStock
                                          ? Colors.green.shade700
                                          : Colors.red.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 7),

                            // ==============================================
                            // DISCOUNT PERCENTAGE
                            // ==============================================

                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: discount > 0
                                    ? const Color(0xFFE8F5E9)
                                    : const Color(0xFFF2F4F8),
                                borderRadius:
                                BorderRadius.circular(7),
                                border: Border.all(
                                  color: discount > 0
                                      ? const Color(0xFFC8E6C9)
                                      : const Color(0xFFE1E5EA),
                                ),
                              ),
                              child: Text(
                                '$discount%',
                                style: TextStyle(
                                  fontSize: 9,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  color: discount > 0
                                      ? Colors.green.shade800
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ),

                            const Spacer(),

                            // ==============================================
                            // SELLING PRICE
                            // ==============================================

                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '₹${_formatPrice(sellingPrice)}',
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF07194A),
                                ),
                              ),
                            ),

                            const SizedBox(height: 5),

                            // ==============================================
                            // ORIGINAL PRICE / MRP
                            // ==============================================

                            if (mrp > sellingPrice && mrp > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '₹${_formatPrice(mrp)}',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1,
                                    color: Colors.grey.shade500,
                                    fontWeight: FontWeight.w500,
                                    decoration:
                                    TextDecoration.lineThrough,
                                    decorationThickness: 1.5,
                                  ),
                                ),
                              ),

                            const Spacer(),

                            // ==============================================
                            // DISTANCE
                            // ==============================================

                            if (distanceKm != null &&
                                distanceKm! < 9998)
                              Row(
                                children: [
                                  Icon(
                                    Icons.location_on_outlined,
                                    size: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 2),
                                  Expanded(
                                    child: Text(
                                      '${distanceKm!.toStringAsFixed(
                                        distanceKm! < 10 ? 1 : 0,
                                      )} km',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 8,
                                        height: 1,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w600,
                                      ),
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

              // ============================================================
              // DIVIDER
              // ============================================================

              Container(
                height: 1,
                color: const Color(0xFFEEF0F3),
              ),

              // ============================================================
              // BOTTOM AREA
              // PRODUCT DESCRIPTION + BRAND + LIKE
              // ============================================================

              Expanded(
                flex: 28,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    11,
                    7,
                    6,
                    7,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // ====================================================
                      // PRODUCT INFORMATION
                      // ====================================================

                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            // ==============================================
                            // PRODUCT NAME / DESCRIPTION
                            // ==============================================

                            Text(
                              product.productName ??
                                  'Unnamed product',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF07194A),
                              ),
                            ),

                            const SizedBox(height: 4),

                            // ==============================================
                            // BRAND
                            // ==============================================

                            Text(
                              brand.isNotEmpty ? brand : 'Brand',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9,
                                height: 1,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 3),

                      // ====================================================
                      // LIKE / WISHLIST BUTTON AT LAST
                      // ====================================================

                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _wishlistLoading
                              ? null
                              : _toggleWishlist,
                          child: Padding(
                            padding: const EdgeInsets.all(7),
                            child: AnimatedSwitcher(
                              duration:
                              const Duration(milliseconds: 180),
                              child: _wishlistLoading
                                  ? const SizedBox(
                                key:
                                ValueKey('wishlist_loading'),
                                width: 20,
                                height: 20,
                                child:
                                CircularProgressIndicator(
                                  strokeWidth: 1.7,
                                ),
                              )
                                  : Icon(
                                _wishlisted
                                    ? Icons.favorite_rounded
                                    : Icons
                                    .favorite_border_rounded,
                                key: ValueKey(_wishlisted),
                                size: 23,
                                color: _wishlisted
                                    ? const Color(0xFFE32626)
                                    : const Color(0xFF172B63),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
*/

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/customer_engagement_service.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/product_video_preview_button.dart';

class ProductCardV2 extends StatefulWidget {
  final ProductModel product;
  final ShopModel? shop;
  final double? distanceKm;

  const ProductCardV2({
    super.key,
    required this.product,
    this.shop,
    this.distanceKm,
  });

  @override
  State<ProductCardV2> createState() => _ProductCardV2State();
}

class _ProductCardV2State extends State<ProductCardV2> {
  final CustomerEngagementService _engagement =
      CustomerEngagementService.instance;

  bool _wishlisted = false;
  bool _wishlistLoading = false;

  ProductModel get product => widget.product;
  double? get distanceKm => widget.distanceKm;

  @override
  void initState() {
    super.initState();
    _loadWishlistState();
  }

  @override
  void didUpdateWidget(covariant ProductCardV2 oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Grid/List children can reuse the same State object for a different
    // product. Refresh the heart whenever that happens.
    if (oldWidget.product.productId != widget.product.productId) {
      _wishlisted = false;
      _wishlistLoading = false;
      _loadWishlistState();
    }
  }

  Future<void> _loadWishlistState() async {
    final productId = product.productId;
    if (productId.trim().isEmpty) return;

    try {
      final value = await _engagement.isWishlisted(productId);
      if (!mounted || product.productId != productId) return;
      setState(() => _wishlisted = value);
    } catch (_) {
      // Leave the current visual state unchanged on a transient read failure.
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  num _number(String key) {
    final value = product.generalAttributes?[key];

    if (value is num) return value;

    return num.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _text(String key) {
    final value = product.generalAttributes?[key];

    if (value == null) return '';

    return value.toString().trim();
  }

  String _formatPrice(num value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }

    return value.toStringAsFixed(2);
  }

  Future<void> _toggleWishlist() async {
    if (_wishlistLoading) return;

    final previousState = _wishlisted;
    final optimisticState = !previousState;

    // Change the heart immediately. If Firestore rejects the action we roll it
    // back below, so the first tap always feels responsive.
    setState(() {
      _wishlistLoading = true;
      _wishlisted = optimisticState;
    });

    try {
      final saved = await _engagement.toggleWishlist(product);
      if (!mounted) return;

      if (_wishlisted != saved) {
        setState(() => _wishlisted = saved);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _wishlisted = previousState);
      }
      Get.snackbar(
        'Wishlist',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) {
        setState(() => _wishlistLoading = false);
      }
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final sellingPrice = _number('sellingPrice');
    final mrp = _number('mrp');

    final int discount = mrp > sellingPrice && mrp > 0
        ? (((mrp - sellingPrice) / mrp) * 100).round()
        : 0;

    final bool inStock =
        product.generalAttributes?['inStock'] != false;

    final String brand = _text('brand').isNotEmpty
        ? _text('brand')
        : _text('brandName').isNotEmpty
        ? _text('brandName')
        : '';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Get.toNamed(
            AppRoutes.customerProductDetailsScreen,
            arguments: product,
            preventDuplicates: false,
          );
        },
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFEDEDED),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.045),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==========================================================
              // PRODUCT IMAGE
              // ~62% OF CARD
              // ==========================================================

              Expanded(
                flex: 62,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: Colors.white,
                      child: CachedNetworkImage(
                        imageUrl: product.mainImage ?? '',
                        fit: BoxFit.cover,
                        placeholder: (_, __) {
                          return Container(
                            color: const Color(0xFFF7F7F7),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.image_outlined,
                              size: 30,
                              color: Colors.grey.shade300,
                            ),
                          );
                        },
                        errorWidget: (_, __, ___) {
                          return Container(
                            color: const Color(0xFFF7F7F7),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 28,
                              color: Colors.grey.shade300,
                            ),
                          );
                        },
                      ),
                    ),

                    if (product.hasVideo)
                      Positioned(
                        top: 7,
                        right: 7,
                        child: ProductVideoPreviewButton(product: product),
                      ),

                    // ====================================================
                    // WISHLIST HEART
                    // ====================================================

                    Positioned(
                      top: product.hasVideo ? 40.0 : 7.0,
                      right: 7,
                      child: Material(
                        color: Colors.white.withOpacity(.90),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _wishlistLoading
                              ? null
                              : _toggleWishlist,
                          child: Container(
                            width: 31,
                            height: 31,
                            alignment: Alignment.center,
                            // Keep showing the heart while the Firestore write
                            // is in flight. `_wishlisted` is changed optimistically
                            // before the await, so the first tap is visible at once.
                            child: Icon(
                              _wishlisted
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 21,
                              color: _wishlisted
                                  ? Colors.red
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // ====================================================
                    // SPECIAL ITEM
                    // ====================================================

                    if (product.isSpecialItem == true)
                      Positioned(
                        top: 7,
                        left: 7,
                        child: Container(
                          width: 27,
                          height: 27,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(.92),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            size: 18,
                            color: Colors.amber,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ==========================================================
              // PRODUCT INFORMATION
              // ~38% OF CARD
              // ==========================================================

              Expanded(
                flex: 38,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    9,
                    7,
                    9,
                    8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ==================================================
                      // BRAND
                      // ==================================================

                      Text(
                        product.productName ?? 'Unnamed product',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,

                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF151515),
                          letterSpacing: .1,
                        ),
                      ),

                      // Show the description before the price, using the old
                      // brand subtitle only if a description is unavailable.
                      if (product.description != null || brand.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          product.description ?? brand.toUpperCase(),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            height: 1.2,
                            fontWeight: FontWeight.w400,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],

                      const Spacer(),

                      // ==================================================
                      // DISCOUNT + MRP + SELLING PRICE
                      // ==================================================

                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment:
                          CrossAxisAlignment.center,
                          children: [
                            Text(
                              '₹${_formatPrice(sellingPrice)}',
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF111111),
                              ),
                            ),
                            const SizedBox(width: 5),

                            if (mrp > sellingPrice && mrp > 0) ...[
                              Text(
                                '₹${_formatPrice(mrp)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 1,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w600,
                                  decoration:
                                  TextDecoration.lineThrough,
                                  decorationThickness: 1.5,
                                ),
                              ),

                              const SizedBox(width: 5),
                            ],


                            if (discount > 0) ...[
                              const Icon(
                                Icons.arrow_downward_rounded,
                                size: 14,
                                color: Color(0xFF079528),
                              ),

                              Text(
                                '$discount%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF079528),
                                ),
                              ),

                              const SizedBox(width: 5),
                            ],
                          ],
                        ),
                      ),

                      const Spacer(),

                      // ==================================================
                      // DISTANCE + STOCK
                      // ==================================================

                      Row(
                        children: [
                          // ==============================================
                          // DISTANCE
                          // ==============================================

                          if (distanceKm != null &&
                              distanceKm! < 9998) ...[
                            Icon(
                              Icons.location_on_outlined,
                              size: 11,
                              color: Colors.grey.shade600,
                            ),

                            const SizedBox(width: 2),

                            Flexible(
                              child: Text(
                                '${distanceKm!.toStringAsFixed(
                                  distanceKm! < 10 ? 1 : 0,
                                )} km',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 8,
                                  height: 1,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ),
                          ],

                          const Spacer(),

                          // ==============================================
                          // STOCK
                          // ==============================================

                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: inStock
                                  ? const Color(0xFF079528)
                                  : Colors.red,
                            ),
                          ),

                          const SizedBox(width: 3),

                          Text(
                            inStock ? 'In Stock' : 'Out',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 8,
                              height: 1,
                              fontWeight: FontWeight.w600,
                              color: inStock
                                  ? const Color(0xFF079528)
                                  : Colors.red,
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
      ),
    );
  }
}