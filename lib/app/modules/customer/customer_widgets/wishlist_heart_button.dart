import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/services/customer_engagement_service.dart';

class WishlistHeartButton extends StatefulWidget {
  const WishlistHeartButton({
    super.key,
    required this.product,
    this.size = 32,
  });

  final ProductModel product;
  final double size;

  @override
  State<WishlistHeartButton> createState() =>
      _WishlistHeartButtonState();
}

class _WishlistHeartButtonState
    extends State<WishlistHeartButton> {

  final CustomerEngagementService _engagement =
      CustomerEngagementService.instance;

  bool _wishlisted = false;
  bool _saving = false;
  int _requestVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  @override
  void didUpdateWidget(
      covariant WishlistHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.product.productId !=
        widget.product.productId) {
      _requestVersion++;
      _wishlisted = false;
      _saving = false;
      _loadState();
    }
  }

  Future<void> _loadState() async {
    final productId = widget.product.productId;
    final request = ++_requestVersion;

    if (productId.trim().isEmpty) return;

    try {
      final saved =
      await _engagement.isWishlisted(productId);

      if (!mounted ||
          request != _requestVersion ||
          _saving) {
        return;
      }

      setState(() {
        _wishlisted = saved;
      });
    } catch (_) {
      // Keep the heart visible if loading fails.
    }
  }

  Future<void> _toggle() async {
    if (_saving) return;

    final product = widget.product;
    final productId = product.productId;
    final previousState = _wishlisted;

    ++_requestVersion;

    // Update the heart immediately.
    setState(() {
      _saving = true;
      _wishlisted = !previousState;
    });

    try {
      final actualState =
      await _engagement.toggleWishlist(product);

      if (!mounted ||
          widget.product.productId != productId) {
        return;
      }

      setState(() {
        _wishlisted = actualState;
      });
    } catch (error) {
      if (!mounted ||
          widget.product.productId != productId) {
        return;
      }

      setState(() {
        _wishlisted = previousState;
      });

      Get.snackbar(
        'Wishlist',
        error.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted &&
          widget.product.productId == productId) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: _wishlisted,
      label: _wishlisted
          ? 'Remove from wishlist'
          : 'Add to wishlist',
      child: Material(
        color: Colors.white.withOpacity(0.94),
        shape: const CircleBorder(),
        elevation: 1,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _saving ? null : _toggle,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Center(
              child: Icon(
                _wishlisted
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: widget.size * 0.65,
                color: _wishlisted
                    ? Colors.red
                    : Colors.grey.shade700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}