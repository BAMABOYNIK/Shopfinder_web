import 'package:flutter/material.dart';

/// Lives inside the shop's outer CustomScrollView. Only painted rows, not
/// Flutter's off-screen cache, should cause another Firestore request.
class ShopProductGrid extends StatefulWidget {
  const ShopProductGrid({
    super.key,
    required this.count,
    required this.buildProduct,
    required this.onNext,
  });
  final int count;
  final IndexedWidgetBuilder buildProduct;
  final Future<void> Function()? onNext;
  @override
  State<ShopProductGrid> createState() => _ShopProductGridState();
}

class _ShopProductGridState extends State<ShopProductGrid> {
  static const grid = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    childAspectRatio: .78,
  );
  int? requested;
  bool near = false;
  @override
  void didUpdateWidget(ShopProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count || oldWidget.onNext == null) {
      requested = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, limits) {
        final count = widget.count;
        final row = grid
            .getLayout(limits)
            .getGeometryForChildIndex(count > 4 ? count - 5 : 0);
        near =
            limits.remainingPaintExtent > 0 &&
            limits.scrollOffset + limits.remainingPaintExtent >=
                row.trailingScrollOffset;
        if (near && count > 0 && widget.onNext != null && requested != count) {
          requested = count;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || requested != count) return;
            if (!near ||
                widget.onNext == null ||
                ModalRoute.of(context)?.isCurrent == false) {
              requested = null;
              return;
            }
            widget.onNext!();
          });
        }
        return SliverGrid.builder(
          gridDelegate: grid,
          itemCount: count,
          itemBuilder: widget.buildProduct,
        );
      },
    );
  }
}
