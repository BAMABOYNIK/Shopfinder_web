import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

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

  static const int productsPerColumn = 2;
  static const double cardAspectRatio = .55; // width / height
  static const double verticalCardGap = 6;
  static const double horizontalColumnGap = 2;

  List<List<ProductModel>> _columns(List<ProductModel> products) {
    final result = <List<ProductModel>>[];
    for (var index = 0; index < products.length; index += productsPerColumn) {
      result.add(
        products.sublist(
          index,
          math.min(index + productsPerColumn, products.length),
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Always read live controller state. The model passed by the parent is a
      // snapshot used for title/type only; pagination/cache lives centrally.
      final availableProducts = controller.productsForDiscoverySection(section.id);
      final visibleProducts = controller.homeProductsForSection(section.id);
      final columns = _columns(visibleProducts);
      final isLoading = controller.isSectionLoading(section.id);
      final loadCount = controller.homeLoadCount(section.id);
      final showSeeAll = controller.homeSectionShouldShowSeeAll(section.id) ||
          (!controller.hasMoreBackendProducts &&
              visibleProducts.length >= availableProducts.length);

      if (availableProducts.isEmpty && !isLoading) {
        return const SizedBox.shrink();
      }

      final cardWidth = MediaQuery.sizeOf(context).width * .35;
      final cardHeight = cardWidth / cardAspectRatio;
      final rowCount = math.max(
        1,
        math.min(productsPerColumn, visibleProducts.length),
      );
      final columnHeight = (cardHeight * rowCount) +
          (verticalCardGap * math.max(0, rowCount - 1));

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
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 5, 5, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...List.generate(columns.length, (columnIndex) {
                      final products = columns[columnIndex];
                      return Padding(
                        padding: const EdgeInsets.only(
                          right: horizontalColumnGap,
                        ),
                        child: SizedBox(
                          width: cardWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(products.length, (rowIndex) {
                              final product = products[rowIndex];
                              final isLast = rowIndex == products.length - 1;
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: isLast ? 0 : verticalCardGap,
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
                        ),
                      );
                    }),
                    if (visibleProducts.isNotEmpty)
                      SizedBox(
                        width: cardWidth,
                        height: columnHeight,
                        child: _SectionEndCard(
                          showSeeAll: showSeeAll,
                          isLoading: isLoading,
                          loadNumber: loadCount,
                          maxLoads: ViewProductsController.maxHomeSectionLoads,
                          batchSize: controller.productPageSize,
                          onPressed: isLoading
                              ? null
                              : showSeeAll
                                  ? onSeeAll
                                  : () => controller.loadMoreHomeSection(section.id),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _SectionEndCard extends StatelessWidget {
  final bool showSeeAll;
  final bool isLoading;
  final int loadNumber;
  final int maxLoads;
  final int batchSize;
  final VoidCallback? onPressed;

  const _SectionEndCard({
    required this.showSeeAll,
    required this.isLoading,
    required this.loadNumber,
    required this.maxLoads,
    required this.batchSize,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Material(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFD5E4FF)),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          showSeeAll
                              ? Icons.arrow_forward_rounded
                              : Icons.add_rounded,
                          size: 25,
                          color: const Color(0xFF1769E8),
                        ),
                ),
                const SizedBox(height: 12),
                Text(
                  isLoading
                      ? 'Loading...'
                      : showSeeAll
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
                Text(
                  showSeeAll
                      ? 'View remaining products'
                      : 'Load next $batchSize products',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
                ),
                if (!showSeeAll && !isLoading) ...[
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
      ),
    );
  }
}
