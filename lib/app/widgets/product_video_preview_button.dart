import 'package:flutter/material.dart';
import '../data/models/product_model.dart';
import 'product_video_player.dart';

/// Place inside the image Stack in the upper-right corner. Invisible when the
/// product does not have a published video. Taps do not open product details.
class ProductVideoPreviewButton extends StatelessWidget {
  final ProductModel product;
  const ProductVideoPreviewButton({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    if (!product.hasVideo) return const SizedBox.shrink();
    return Material(
      color: Colors.black.withOpacity(.78),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => showProductVideoPreview(context, product.videoUrl!),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.play_arrow_rounded, size: 15, color: Colors.white),
            SizedBox(width: 1),
            Text('Preview', style: TextStyle(
              fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
