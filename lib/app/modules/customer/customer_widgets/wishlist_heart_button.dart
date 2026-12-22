import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/customer_engagement_service.dart';

class WishlistHeartButton extends StatefulWidget {
  const WishlistHeartButton({super.key, required this.product, this.size = 32});

  final ProductModel product;
  final double size;

  @override
  State<WishlistHeartButton> createState() => _WishlistHeartButtonState();
}

class _WishlistHeartButtonState extends State<WishlistHeartButton> {
  final CustomerEngagementService _engagement =
      CustomerEngagementService.instance;

  late Stream<({bool saved, bool busy})> _heart = _engagement.heart(
    widget.product.productId,
  );
  @override
  void didUpdateWidget(covariant WishlistHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.productId != widget.product.productId) {
      _heart = _engagement.heart(widget.product.productId);
    }
  }

  Future<void> _toggle() async {
    try {
      await _engagement.toggleWishlist(widget.product);
    } catch (error) {
      if (mounted)
        Get.snackbar(
          'Wishlist',
          error.toString(),
          snackPosition: SnackPosition.BOTTOM,
        );
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    key: ValueKey(widget.product.productId),
    stream: _heart,
    builder: (context, snapshot) {
      final saved = snapshot.data?.saved ?? false;
      final saving = snapshot.data?.busy ?? false;
      return Semantics(
        button: true,
        toggled: saved,
        label: saved ? 'Remove from wishlist' : 'Add to wishlist',
        child: Material(
          color: Colors.white.withOpacity(0.94),
          shape: const CircleBorder(),
          elevation: 1,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: saving ? null : _toggle,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Center(
                child: Icon(
                  saved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: widget.size * 0.65,
                  color: saved ? Colors.red : Colors.grey.shade700,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
