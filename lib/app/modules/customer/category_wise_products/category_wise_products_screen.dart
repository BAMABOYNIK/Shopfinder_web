/*
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/ProductCardCompact.dart';
import 'category_wise_products_controller.dart'; // Assuming this is the correct import for AppColors

class CategoryWiseProductsScreen extends StatelessWidget {
  const CategoryWiseProductsScreen({super.key});

  int _calculateItemCount(
    List<ProductModel> displayProducts,
    List<ProductModel> allProductsInCat,
    bool isSearching,
  ) {
    if (isSearching) {
      return displayProducts.length; // Show all when searching
    }

    // When not searching:
    if (allProductsInCat.length > 10) {
      return 11; // 10 products + 1 "View All" card
    } else {
      return displayProducts.length; // All products (≤10)
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CategoryWiseProductsController>();

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),

      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppColors.success,//.withOpacity(0.5),
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${UserGlobal.instance.fullName ?? 'Guest'}!',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: controller.chooseLocation,
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 12,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      Get.find<GlobalLocationService>()
                          .displayLocation
                          .value, // Dynamic location
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 10,
                      color: Colors.white70,
                    ), // Arrow '>'
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Obx(
              () => GestureDetector(
                onTap: controller.toggleSearch,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Icon(
                      !controller.isSearchActive.value
                          ? Icons.search
                          : Icons.search_off_outlined,

                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 10),
            GestureDetector(
              onTap: () => controller.showFilters,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Icon(Icons.tune, color: Colors.blue.shade700),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return _buildShimmerLoading();
          }

          return Stack(
            children: [
              ListView(
                children: [
                  Divider(
                    height: 1,
                    color: AppColors.white.withOpacity(0.5),
                    thickness: 2.5,
                  ),
                  const SizedBox(height: 10),
                  _buildCategoryProductsSections(controller),
                ],
              ),
              if (controller.isSearchActive.value)
                Positioned(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: _buildSearchBar(),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildSearchBar() {
    final controller = Get.find<CategoryWiseProductsController>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: controller.searchController, // ← connect here
          onChanged: (value) {
            // Optional: you can keep this for extra safety
            controller.searchQuery.value = value.trim();
          },
          decoration: InputDecoration(
            hintText: 'Search products...',
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
            suffixIcon: Obx(
              () =>
                  controller.searchQuery.value.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: controller.clearSearch,
                        color: Colors.grey[600],
                      )
                      : Container(
                        margin: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade700,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.tune,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ),
    );
  }

  // Category Products Sections
  // In _buildCategoryProductsSections
  Widget _buildCategoryProductsSections(
    CategoryWiseProductsController controller,
  ) {
    if (controller.displayedCategoryProducts.isEmpty) {
      return _buildEmptyState(controller.searchQuery.value.isNotEmpty);
    }

    return Column(
      children:
          controller.categories.map((category) {
            final allProductsInCat =
                controller.displayedCategoryProducts[category.categoryId] ?? [];

            // When searching → show ALL products
            // When NOT searching → limit to 10 + View All button
            final bool isSearching = controller.searchQuery.value.isNotEmpty;
            final displayProducts =
                isSearching
                    ? allProductsInCat
                    : allProductsInCat.length > 10
                    ? allProductsInCat.take(10).toList()
                    : allProductsInCat;

            if (displayProducts.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    "${category.name} Products",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 250,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: _calculateItemCount(
                      displayProducts,
                      allProductsInCat,
                      isSearching,
                    ),
                    itemBuilder: (context, index) {
                      // Determine if this is the last item and should show "View All"
                      final bool showViewAll =
                          !isSearching &&
                          allProductsInCat.length > 10 &&
                          index ==
                              _calculateItemCount(
                                    displayProducts,
                                    allProductsInCat,
                                    isSearching,
                                  ) -
                                  1;

                      if (showViewAll) {
                        return _buildViewAllCard(category, controller);
                      } else {
                        // Normal product card
                        final productIndex = index;
                        // return _buildProductCard(displayProducts[productIndex]);
                        return ProductCardCompact(
                          product: displayProducts[productIndex],
                        );
                      }
                    },
                  ),
                ),

                const SizedBox(height: 16),
              ],
            );
          }).toList(),
    );
  }

  // Empty State (same as dashboard)
  Widget _buildEmptyState([bool isSearching = false]) {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white38,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            isSearching ? Icons.search_off : Icons.shopping_bag_outlined,
            size: 80,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            isSearching ? 'No results found' : 'No products found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSearching
                ? 'Try searching with different keywords'
                : 'Try adjusting filters',
            style: TextStyle(fontSize: 14, color: Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Shimmer Loading Effect (adapted from dashboard)
  Widget _buildShimmerLoading() {
    return ListView(
      padding: const EdgeInsets.only(top: 16),
      children: [
        // Search Bar Shimmer
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Multiple Category Sections Shimmer
        ...List.generate(3, (index) => _buildCategorySectionShimmer()),
      ],
    );
  }

  Widget _buildViewAllCard(
    CategoryModel category,
    CategoryWiseProductsController controller,
  ) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 150, // Same width as product cards
        margin: const EdgeInsets.only(right: 0),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: InkWell(
          onTap: () {
            final products =
                controller.displayedCategoryProducts[category.categoryId] ?? [];

            Get.toNamed(
              AppRoutes.customerCategoryProductsFull,
              // ← Must be a String like '/category-products-full'
              arguments: {
                'categoryId': category.categoryId ?? 'unknown',
                'categoryName': category.name ?? 'Products',
                'products': products,
              },
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.blue,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'View All',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${category.name} Products',
                style: TextStyle(fontSize: 10, color: Colors.grey[700]),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySectionShimmer() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 24,
              width: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 4,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
*/

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../home_product_sections/discovery_section_widget.dart'
    show DiscoverySectionWidget;
import '../home_product_sections/product_card_v2.dart';
import '../view_products_screen/view_products_controller.dart';
import 'category_wise_products_controller.dart';

const int _pageSize = 10;

class CategoryWiseProductsScreen extends StatefulWidget {
  const CategoryWiseProductsScreen({super.key});

  @override
  State<CategoryWiseProductsScreen> createState() =>
      _CategoryWiseProductsScreenState();
}

class _CategoryWiseProductsScreenState extends State<CategoryWiseProductsScreen> {
  late final CategoryWiseProductsController _categories;
  late final GlobalLocationService _location;
  late final ViewProductsController _cardDetails;
  final _visibleByCategory = <Object, int>{};

  @override
  void initState() {
    super.initState();
    _categories = Get.find<CategoryWiseProductsController>();
    _location = Get.find<GlobalLocationService>();

    // ProductCardV2 uses the same shop and distance lookups as the Products tab.
    _cardDetails = Get.isRegistered<ViewProductsController>()
        ? Get.find<ViewProductsController>()
        : Get.put(ViewProductsController(), permanent: true);
  }

  void _seeAll(CategoryModel category) {
    final products = _categories.displayedCategoryProducts[category.categoryId];
    Get.toNamed(
      AppRoutes.customerCategoryProductsFull,
      arguments: {
        'categoryId': category.categoryId ?? 'unknown',
        'categoryName': category.name ?? 'Products',
        'products': List<ProductModel>.of(products ?? const <ProductModel>[]),
      },
    );
  }

  void _openFilters() {
    final Object? action = _categories.showFilters;
    if (action is RxBool) {
      action.value = true;
    } else if (action is VoidCallback) {
      action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canGoBack = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final actionDecoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
    );

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: AppColors.success,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          ),
          child: Material(
            color: AppColors.success,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: kToolbarHeight,
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        tooltip: canGoBack ? 'Back' : 'Choose location',
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          canGoBack ? Icons.arrow_back : Icons.location_on,
                          color: Colors.blue.shade700,
                          size: 20,
                        ),
                        onPressed: canGoBack
                            ? () => Navigator.of(context).maybePop()
                            : _categories.chooseLocation,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ' ${UserGlobal.instance.fullName ?? 'Guest'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          GestureDetector(
                            onTap: _categories.chooseLocation,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 12,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 2),
                                Flexible(
                                  child: Obx(
                                        () => Text(
                                      _location.displayLocation.value,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.normal,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 10,
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Obx(
                          () => Semantics(
                        button: true,
                        label: _categories.isSearchActive.value
                            ? 'Close search'
                            : 'Search products',
                        child: GestureDetector(
                          onTap: _categories.toggleSearch,
                          child: Container(
                            decoration: actionDecoration,
                            padding: const EdgeInsets.all(8),
                            child: Icon(
                              _categories.isSearchActive.value
                                  ? Icons.search_off_outlined
                                  : Icons.search,
                              size: 24,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DecoratedBox(
                      decoration: actionDecoration,
                      child: IconButton(
                        tooltip: 'Filters',
                        onPressed: _openFilters,
                        icon: Icon(Icons.tune, color: Colors.blue.shade700),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
        child: SafeArea(top: false, bottom: false, child: Obx(_buildBody)),
      ),
    );
  }

  Widget _buildBody() {
    final searching = _categories.searchQuery.value.trim().isNotEmpty;
    final loading = _categories.isLoading.value;
    final grouped = _categories.displayedCategoryProducts;
    final shelves = <Widget>[];

    for (final category in _categories.categories) {
      final products = grouped[category.categoryId];
      if (products == null || products.isEmpty) continue;

      final Object id = category.categoryId ?? category;
      final total = products.length;
      final visible = searching
          ? total
          : math.min(_visibleByCategory[id] ?? _pageSize, total);
      final nextCount = math.min(_pageSize, total - visible);
      final name = category.name?.trim() ?? '';

      shelves.add(
        _CategoryShelf(
          key: ValueKey<Object>(id),
          scrollKey: PageStorageKey<Object>(id),
          title: name.isEmpty ? 'Products' : '$name Products',
          products: products.take(visible).toList(growable: false),
          cardDetails: _cardDetails,
          total: total,
          nextCount: nextCount,
          isSearching: searching,
          isLoading: loading,
          onSeeAll: () => _seeAll(category),
          onLoadMore: () {
            setState(() => _visibleByCategory[id] = visible + nextCount);
          },
        ),
      );
    }

    return Column(
      children: [
        if (_categories.isSearchActive.value)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _categories.searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (value) => _categories.searchQuery.value = value.trim(),
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searching
                    ? IconButton(
                  tooltip: 'Clear search',
                  onPressed: _categories.clearSearch,
                  icon: const Icon(Icons.clear),
                )
                    : const SizedBox.shrink(),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        Expanded(
          child: CustomScrollView(
            key: const PageStorageKey<String>('category-wise-discovery-list'),
            slivers: [
              if (shelves.isNotEmpty)
                SliverList(delegate: SliverChildListDelegate(shelves))
              else if (loading)
                const SliverToBoxAdapter(
                  child: _ViewProductsSectionsSkeleton(),
                )
              else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: searching
                      ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.search_off,
                            size: 60,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No results for “${_categories.searchQuery.value}”',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Try another keyword or adjust your filters.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                      : const Center(
                    child: Text('No products match the selected filters.'),
                  ),
                ),
              if (shelves.isNotEmpty)
                const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryShelf extends StatelessWidget {
  const _CategoryShelf({
    super.key,
    required this.scrollKey,
    required this.title,
    required this.products,
    required this.cardDetails,
    required this.total,
    required this.nextCount,
    required this.isSearching,
    required this.isLoading,
    required this.onSeeAll,
    required this.onLoadMore,
  });

  final Key scrollKey;
  final String title;
  final List<ProductModel> products;
  final ViewProductsController cardDetails;
  final int total;
  final int nextCount;
  final bool isSearching;
  final bool isLoading;
  final VoidCallback onSeeAll;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    // The discovery widget looks up placement IDs. Use its card geometry with
    // the products that the category controller has already grouped and filtered.
    const perColumn = DiscoverySectionWidget.productsPerColumn;
    const verticalGap = DiscoverySectionWidget.verticalCardGap;
    final cardWidth = MediaQuery.sizeOf(context).width * .35;
    final cardHeight = cardWidth / DiscoverySectionWidget.cardAspectRatio;
    final rowCount = math.min(perColumn, products.length);
    final columnHeight = cardHeight * rowCount + verticalGap * (rowCount - 1);
    final columnCount = (products.length + perColumn - 1) ~/ perColumn;
    final showSeeAll = nextCount == 0;

    Widget buildColumn(BuildContext context, int columnIndex) {
      if (columnIndex == columnCount) {
        return SizedBox(
          width: cardWidth,
          height: columnHeight,
          child: _SectionEndCard(
            showSeeAll: showSeeAll,
            isLoading: isLoading,
            loadNumber: (products.length - 1) ~/ _pageSize,
            maxLoads: (total + _pageSize - 1) ~/ _pageSize,
            batchSize: nextCount,
            onPressed: isLoading ? null : (showSeeAll ? onSeeAll : onLoadMore),
          ),
        );
      }

      final start = columnIndex * perColumn;
      final length = math.min(perColumn, products.length - start);
      return Padding(
        padding: const EdgeInsets.only(
          right: DiscoverySectionWidget.horizontalColumnGap,
        ),
        child: SizedBox(
          width: cardWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(length, (rowIndex) {
              final product = products[start + rowIndex];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: rowIndex == length - 1 ? 0 : verticalGap,
                ),
                child: SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: ProductCardV2(
                    product: product,
                    shop: cardDetails.shopFor(product),
                    distanceKm: cardDetails.distanceFor(product),
                  ),
                ),
              );
            }),
          ),
        ),
      );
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
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        total == 1 ? '1 product' : '$total products',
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
            child: SizedBox(
              height: columnHeight,
              child: StreamBuilder<bool>(
                stream: cardDetails.isLoading.stream,
                builder: (context, snapshot) => ListView.builder(
                  key: scrollKey,
                  primary: false,
                  padding: EdgeInsets.zero,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: columnCount + (isSearching ? 0 : 1),
                  itemBuilder: buildColumn,
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
                      : batchSize == 1
                      ? 'Load next product'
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

class _ViewProductsSectionsSkeleton extends StatelessWidget {
  const _ViewProductsSectionsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        4,
            (index) => const _DiscoverySectionSkeleton(),
      ),
    );
  }
}

class _DiscoverySectionSkeleton extends StatelessWidget {
  const _DiscoverySectionSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        5,
        6,
        5,
        6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.94),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              18,
              20,
              18,
              16,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Shimmer.fromColors(
                    baseColor: Colors.grey.shade300,
                    highlightColor: Colors.grey.shade100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 155,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),

                        const SizedBox(height: 8),

                        Container(
                          width: 260,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Container(
                    width: 58,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade200,
          ),

          SizedBox(
            height: 350,
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                10,
                10,
                10,
                10,
              ),
              children: const [
                _DiscoveryProductCardSkeleton(),

                SizedBox(width: 8),

                _DiscoveryLoadMoreSkeleton(),

                SizedBox(width: 8),

                _DiscoveryProductCardSkeleton(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryProductCardSkeleton extends StatelessWidget {
  const _DiscoveryProductCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: 185,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 205,
              color: Colors.white,
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  12,
                  12,
                  12,
                  10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 145,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const SizedBox(height: 6),

                    Container(
                      width: 105,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const SizedBox(height: 9),

                    Container(
                      width: 75,
                      height: 11,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        Container(
                          width: 47,
                          height: 17,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),

                        const SizedBox(width: 7),

                        Container(
                          width: 38,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),

                        const SizedBox(width: 7),

                        Container(
                          width: 38,
                          height: 13,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Container(
                          width: 58,
                          height: 11,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),

                        const Spacer(),

                        Container(
                          width: 52,
                          height: 11,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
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

class _DiscoveryLoadMoreSkeleton extends StatelessWidget {
  const _DiscoveryLoadMoreSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: 185,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.grey.shade200,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),

            const SizedBox(height: 26),

            Container(
              width: 92,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: 105,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            const SizedBox(height: 7),

            Container(
              width: 65,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            const SizedBox(height: 18),

            Container(
              width: 28,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
