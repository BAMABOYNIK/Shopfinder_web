/*import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/models/product_model.dart';
import '../view_products_screen/view_products_controller.dart';
import 'discovery_section_model.dart';
import 'product_card_v2.dart';

class DiscoverySectionWidget extends StatelessWidget {
  final DiscoverySectionModel section;
  final ViewProductsController controller;
  final VoidCallback onSeeAll;

  const DiscoverySectionWidget({
    super.key,
    required this.section,
    required this.controller,
    required this.onSeeAll,
  });

  List<List<ProductModel>> _columns() {
    final result = <List<ProductModel>>[];
    for (var index = 0; index < section.products.length; index += 2) {
      result.add(
        section.products.sublist(
          index,
          math.min(index + 2, section.products.length),
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columns();
    const double cardAspectRatio = 0.55; // width / height
    // CHANGE ONLY THIS VALUE
    final double cardWidth = MediaQuery.sizeOf(context).width * .43;

// AUTO-CALCULATED
    final double cardHeight = cardWidth / cardAspectRatio;

    if (columns.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(3, 8, 3, 1),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.92),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 10, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        section.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onSeeAll,
                  child: const Text('See all'),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade200,
          ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const PageScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(5, 5, 5, 8),
              itemCount: columns.length,
              separatorBuilder: (_, __) => const SizedBox(width: 2),
              itemBuilder: (context, columnIndex) {
                final products = columns[columnIndex];
               /* return SizedBox(
                  width: cardWidth,
                  child: Column(
                    children: List.generate(2, (rowIndex) {
                      if (rowIndex >= products.length) {
                        return const Expanded(child: SizedBox());
                      }

                      final product = products[rowIndex];
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            bottom: rowIndex == 1 ? 0 : 8,
                          ),
                          child: ProductCardV2(
                            product: product,
                            shop: controller.shopFor(product),
                            distanceKm: controller.distanceFor(product),
                          ),
                        ),
                      );
                    }),
                  ),
                );*/
                return SizedBox(
                  width: cardWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(2, (rowIndex) {
                      if (rowIndex >= products.length) {
                        return const SizedBox.shrink();
                      }

                      final product = products[rowIndex];

                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: rowIndex == 1 ? 0 : 6,
                        ),
                        child: SizedBox(
                          width: cardWidth,
                          height: cardHeight,
                          child: ProductCardV2(
                            product: product,
                            shop: controller.shopFor(product),
                            distanceKm: controller.distanceFor(product),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
*/

/*import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/models/product_model.dart';
import '../view_products_screen/view_products_controller.dart';
import 'discovery_section_model.dart';
import 'product_card_v2.dart';

class DiscoverySectionWidget extends StatelessWidget {
  final DiscoverySectionModel section;
  final ViewProductsController controller;
  final VoidCallback onSeeAll;

  const DiscoverySectionWidget({
    super.key,
    required this.section,
    required this.controller,
    required this.onSeeAll,
  });

  // ============================================================
  // SETTINGS
  // ============================================================

  // Number of products vertically in one column.
  static const int productsPerColumn = 2;

  // width / height
  static const double cardAspectRatio = 0.55;

  // Vertical gap between cards.
  static const double verticalCardGap = 6;

  // Horizontal gap between columns.
  static const double horizontalColumnGap = 2;

  List<List<ProductModel>> _columns() {
    final result = <List<ProductModel>>[];

    for (
    var index = 0;
    index < section.products.length;
    index += productsPerColumn
    ) {
      result.add(
        section.products.sublist(
          index,
          math.min(
            index + productsPerColumn,
            section.products.length,
          ),
        ),
      );
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columns();

    if (columns.isEmpty) {
      return const SizedBox.shrink();
    }

    // ============================================================
    // CARD SIZE
    // ============================================================

    // CHANGE ONLY THIS TO INCREASE / DECREASE PRODUCT CARD WIDTH.
    final double cardWidth =
        MediaQuery.sizeOf(context).width * .35;

    // Height automatically follows the width.
    final double cardHeight =
        cardWidth / cardAspectRatio;

    // ============================================================
    // NUMBER OF ACTUAL ROWS
    // ============================================================

    // Example:
    // 1 product  -> 1 row
    // 2+ products -> max 2 rows
    final int rowCount = math.min(
      productsPerColumn,
      section.products.length,
    );

    // ============================================================
    // PRODUCT AREA HEIGHT
    // ============================================================

    final double productsHeight =
        (cardHeight * rowCount) +
            (verticalCardGap * math.max(0, rowCount - 1));

    return Container(
      margin: const EdgeInsets.fromLTRB(
        3,
        8,
        3,
        1,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.92),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      // IMPORTANT:
      // Allows container height to follow its children.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ======================================================
          // SECTION HEADER
          // ======================================================

          Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              14,
              10,
              8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        maxLines: 1,
                        overflow:
                        TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight:
                          FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        section.subtitle,
                        maxLines: 1,
                        overflow:
                        TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color:
                          Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                TextButton(
                  onPressed: onSeeAll,
                  child: const Text('See all'),
                ),
              ],
            ),
          ),

          // ======================================================
          // DIVIDER AFTER HEADING
          // ======================================================

          Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade200,
          ),

          // ======================================================
          // PRODUCT AREA
          // ======================================================

          SizedBox(
            // 5 top + products + 8 bottom
            height: productsHeight + 13,

            child: ListView.separated(
              scrollDirection: Axis.horizontal,

              // Horizontal scrolling only.
              physics:
              const BouncingScrollPhysics(),

              padding:
              const EdgeInsets.fromLTRB(
                5,
                5,
                5,
                8,
              ),

              itemCount: columns.length,

              separatorBuilder: (_, __) =>
              const SizedBox(
                width: horizontalColumnGap,
              ),

              itemBuilder:
                  (context, columnIndex) {
                final products =
                columns[columnIndex];

                return SizedBox(
                  width: cardWidth,
                  child: Column(
                    mainAxisSize:
                    MainAxisSize.min,
                    children: List.generate(
                      products.length,
                          (rowIndex) {
                        final product =
                        products[rowIndex];

                        final bool isLast =
                            rowIndex ==
                                products.length - 1;

                        return Padding(
                          padding:
                          EdgeInsets.only(
                            bottom: isLast
                                ? 0
                                : verticalCardGap,
                          ),
                          child: SizedBox(
                            width: cardWidth,
                            height: cardHeight,
                            child:
                            ProductCardV2(
                              product: product,
                              shop: controller
                                  .shopFor(
                                product,
                              ),
                              distanceKm:
                              controller
                                  .distanceFor(
                                product,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}*/

/*import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/models/product_model.dart';
import '../view_products_screen/view_products_controller.dart';
import 'discovery_section_model.dart';
import 'product_card_v2.dart';

class DiscoverySectionWidget extends StatelessWidget {
  final DiscoverySectionModel section;
  final ViewProductsController controller;
  final VoidCallback onSeeAll;

  const DiscoverySectionWidget({
    super.key,
    required this.section,
    required this.controller,
    required this.onSeeAll,
  });

  // ============================================================
  // SETTINGS
  // ============================================================

  // Number of products vertically.
  static const int productsPerColumn = 2;

  // Width / Height
  static const double cardAspectRatio = 0.55;

  // Gap between products vertically.
  static const double verticalCardGap = 6;

  // Gap between columns horizontally.
  static const double horizontalColumnGap = 2;

  List<List<ProductModel>> _columns() {
    final result = <List<ProductModel>>[];

    for (
    var index = 0;
    index < section.products.length;
    index += productsPerColumn
    ) {
      result.add(
        section.products.sublist(
          index,
          math.min(
            index + productsPerColumn,
            section.products.length,
          ),
        ),
      );
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final columns = _columns();

    if (columns.isEmpty) {
      return const SizedBox.shrink();
    }

    // ============================================================
    // CARD SIZE
    // ============================================================

    // CHANGE ONLY THIS VALUE TO CHANGE CARD SIZE.
    final double cardWidth =
        MediaQuery.sizeOf(context).width * 0.35;

    // Height automatically follows width.
    final double cardHeight =
        cardWidth / cardAspectRatio;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        3,
        8,
        3,
        1,
      ),

      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.92),

        borderRadius: BorderRadius.circular(10),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      // ============================================================
      // IMPORTANT
      //
      // NO HEIGHT
      // NO EXPANDED
      // NO FIXED SECTION SIZE
      //
      // Container wraps everything automatically.
      // ============================================================

      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ========================================================
          // HEADER
          // ========================================================

          Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              14,
              10,
              8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        section.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                TextButton(
                  onPressed: onSeeAll,
                  child: const Text('See all'),
                ),
              ],
            ),
          ),

          // ========================================================
          // DIVIDER
          // ========================================================

          Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade200,
          ),

          // ========================================================
          // PRODUCTS
          //
          // SingleChildScrollView allows Flutter to use the actual
          // height of the cards instead of requiring a fixed height.
          // ========================================================

          Padding(
            padding: const EdgeInsets.fromLTRB(
              5,
              5,
              5,
              8,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,

              physics: const BouncingScrollPhysics(),

              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: List.generate(
                  columns.length,
                      (columnIndex) {
                    final products =
                    columns[columnIndex];

                    return Padding(
                      padding: EdgeInsets.only(
                        right:
                        columnIndex ==
                            columns.length - 1
                            ? 0
                            : horizontalColumnGap,
                      ),

                      child: SizedBox(
                        width: cardWidth,

                        child: Column(
                          mainAxisSize: MainAxisSize.min,

                          children: List.generate(
                            products.length,
                                (rowIndex) {
                              final product =
                              products[rowIndex];

                              final bool isLast =
                                  rowIndex ==
                                      products.length - 1;

                              return Padding(
                                padding:
                                EdgeInsets.only(
                                  bottom: isLast
                                      ? 0
                                      : verticalCardGap,
                                ),

                                child: SizedBox(
                                  width: cardWidth,

                                  // CARD HEIGHT IS BASED
                                  // ONLY ON CARD WIDTH.
                                  height: cardHeight,

                                  child: ProductCardV2(
                                    product: product,

                                    shop: controller
                                        .shopFor(product),

                                    distanceKm:
                                    controller
                                        .distanceFor(
                                      product,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}*/

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/models/product_model.dart';
import '../view_products_screen/view_products_controller.dart';
import 'discovery_section_model.dart';
import 'product_card_v2.dart';

class DiscoverySectionWidget extends StatefulWidget {
  final DiscoverySectionModel section;
  final ViewProductsController controller;
  final VoidCallback onSeeAll;

  const DiscoverySectionWidget({
    super.key,
    required this.section,
    required this.controller,
    required this.onSeeAll,
  });

  @override
  State<DiscoverySectionWidget> createState() =>
      _DiscoverySectionWidgetState();
}

class _DiscoverySectionWidgetState
    extends State<DiscoverySectionWidget> {
  // ============================================================
  // SETTINGS
  // ============================================================

  // Products vertically in one column.
  static const int productsPerColumn = 2;

  // width / height
  static const double cardAspectRatio = 0.55;

  // Vertical space between products.
  static const double verticalCardGap = 6;

  // Horizontal space between columns.
  static const double horizontalColumnGap = 2;

  // ============================================================
  // LOAD MORE SETTINGS
  // ============================================================

  // Products initially visible.
  //
  // 6 products with 2 rows =
  // 3 columns initially visible.
  static const int initialVisibleProducts = 6;

  // Every Load More press reveals this many additional products.
  //
  // 4 products =
  // 2 more columns when productsPerColumn = 2.
  static const int productsPerLoad = 4;

  // Load More can be pressed only 3 times.
  static const int maxLoadMorePresses = 3;

  int _loadMorePresses = 0;

  // ============================================================
  // HELPERS
  // ============================================================

  int get _requestedVisibleProducts {
    return initialVisibleProducts +
        (_loadMorePresses * productsPerLoad);
  }

  int get _visibleProductCount {
    return math.min(
      _requestedVisibleProducts,
      widget.section.products.length,
    );
  }

  List<ProductModel> get _visibleProducts {
    return widget.section.products
        .take(_visibleProductCount)
        .toList();
  }

  List<List<ProductModel>> _columns(
      List<ProductModel> products,
      ) {
    final result = <List<ProductModel>>[];

    for (
    var index = 0;
    index < products.length;
    index += productsPerColumn
    ) {
      result.add(
        products.sublist(
          index,
          math.min(
            index + productsPerColumn,
            products.length,
          ),
        ),
      );
    }

    return result;
  }

  bool get _hasMoreProducts {
    return _visibleProductCount <
        widget.section.products.length;
  }

  // After 3 Load More presses,
  // button becomes See All.
  bool get _showSeeAll {
    return _loadMorePresses >= maxLoadMorePresses;
  }

  void _handleEndAction() {
    // ==========================================================
    // FOURTH ACTION = SEE ALL
    // ==========================================================

    if (_showSeeAll) {
      widget.onSeeAll();
      return;
    }

    // ==========================================================
    // NO MORE LOCAL PRODUCTS
    // ==========================================================

    if (!_hasMoreProducts) {
      widget.onSeeAll();
      return;
    }

    // ==========================================================
    // LOAD MORE
    // ==========================================================

    setState(() {
      _loadMorePresses++;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.section.products.isEmpty) {
      return const SizedBox.shrink();
    }

    final visibleProducts = _visibleProducts;
    final columns = _columns(visibleProducts);

    // ============================================================
    // CARD SIZE
    // ============================================================

    // CHANGE ONLY THIS VALUE FOR CARD WIDTH.
    final double cardWidth =
        MediaQuery.sizeOf(context).width * 0.35;

    // Height automatically adjusts according to card width.
    final double cardHeight =
        cardWidth / cardAspectRatio;

    // Number of rows actually being displayed.
    final int rowCount = math.min(
      productsPerColumn,
      visibleProducts.length,
    );

    // Full height occupied by a column.
    final double columnHeight =
        (cardHeight * rowCount) +
            (verticalCardGap *
                math.max(0, rowCount - 1));

    return Container(
      margin: const EdgeInsets.fromLTRB(
        3,
        8,
        3,
        1,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.92),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      // Container wraps its content.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ======================================================
          // SECTION HEADING
          // ======================================================

          Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              14,
              10,
              8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.section.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.section.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                // Existing See All in heading.
                TextButton(
                  onPressed: widget.onSeeAll,
                  child: const Text('See all'),
                ),
              ],
            ),
          ),

          // ======================================================
          // DIVIDER
          // ======================================================

          Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade200,
          ),

          // ======================================================
          // PRODUCTS
          // ======================================================

          Padding(
            padding: const EdgeInsets.fromLTRB(
              5,
              5,
              5,
              8,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),

              child: Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  // =================================================
                  // PRODUCT COLUMNS
                  // =================================================

                  ...List.generate(
                    columns.length,
                        (columnIndex) {
                      final products =
                      columns[columnIndex];

                      return Padding(
                        padding: const EdgeInsets.only(
                          right: horizontalColumnGap,
                        ),
                        child: SizedBox(
                          width: cardWidth,
                          child: Column(
                            mainAxisSize:
                            MainAxisSize.min,
                            children: List.generate(
                              products.length,
                                  (rowIndex) {
                                final product =
                                products[rowIndex];

                                final bool isLast =
                                    rowIndex ==
                                        products.length - 1;

                                return Padding(
                                  padding:
                                  EdgeInsets.only(
                                    bottom: isLast
                                        ? 0
                                        : verticalCardGap,
                                  ),
                                  child: SizedBox(
                                    width: cardWidth,
                                    height: cardHeight,
                                    child:
                                    ProductCardV2(
                                      product: product,
                                      shop: widget
                                          .controller
                                          .shopFor(
                                        product,
                                      ),
                                      distanceKm: widget
                                          .controller
                                          .distanceFor(
                                        product,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // =================================================
                  // LAST WIDGET
                  // LOAD MORE -> SEE ALL
                  // =================================================

                  SizedBox(
                    width: cardWidth,
                    height: columnHeight,
                    child: _SectionEndCard(
                      showSeeAll: _showSeeAll ||
                          !_hasMoreProducts,
                      loadNumber:
                      _loadMorePresses,
                      maxLoads:
                      maxLoadMorePresses,
                      onPressed:
                      _handleEndAction,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================================================================
// LAST LOAD MORE / SEE ALL WIDGET
// ================================================================

class _SectionEndCard extends StatelessWidget {
  final bool showSeeAll;
  final int loadNumber;
  final int maxLoads;
  final VoidCallback onPressed;

  const _SectionEndCard({
    required this.showSeeAll,
    required this.loadNumber,
    required this.maxLoads,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8FAFD),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.shade200,
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ==================================================
              // ICON
              // ==================================================

              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFD5E4FF),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  showSeeAll
                      ? Icons.arrow_forward_rounded
                      : Icons.add_rounded,
                  size: 25,
                  color: const Color(0xFF1769E8),
                ),
              ),

              const SizedBox(height: 12),

              // ==================================================
              // TITLE
              // ==================================================

              Text(
                showSeeAll
                    ? 'See all'
                    : 'Load more',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),

              const SizedBox(height: 5),

              // ==================================================
              // SUBTEXT
              // ==================================================

              Text(
                showSeeAll
                    ? 'View all products'
                    : 'More products',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.grey.shade600,
                ),
              ),

              if (!showSeeAll) ...[
                const SizedBox(height: 7),

                Text(
                  '${loadNumber + 1}/$maxLoads',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}