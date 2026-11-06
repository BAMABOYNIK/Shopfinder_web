/*import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/product_visibility_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/customer_chrome_controller.dart';
import '../home_product_sections/discovery_section_model.dart';
import '../home_product_sections/discovery_section_widget.dart';
import '../home_product_sections/product_card_v2.dart';
import 'product_filter_sheet.dart';
import 'view_products_controller.dart';

class ViewProductsScreen extends StatefulWidget {
  const ViewProductsScreen({super.key});

  @override
  State<ViewProductsScreen> createState() => _ViewProductsScreenState();
}

class _ViewProductsScreenState extends State<ViewProductsScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _chromeAnimationDuration = Duration(milliseconds: 360);
  static const Duration _temporaryTopDuration = Duration(seconds: 5);
  // Category strip is intentionally hidden on this page. Keep the widget code
  // below available for future reuse, but do not reserve vertical space for it.
  static const double _topChromeHeight = kToolbarHeight;

  Timer? _topChromeTimer;
  late final AnimationController _temporaryChromeController;
  bool _temporaryChromeVisible = false;

  @override
  void initState() {
    super.initState();
    _temporaryChromeController = AnimationController(
      vsync: this,
      duration: _chromeAnimationDuration,
      value: 1,
    );
  }

  @override
  void dispose() {
    _topChromeTimer?.cancel();
    _temporaryChromeController.dispose();
    super.dispose();
  }

  void _scheduleTemporaryTopHide() {
    _topChromeTimer?.cancel();
    _topChromeTimer = Timer(_temporaryTopDuration, () {
      unawaited(_hideTemporaryChrome());
    });
  }

  Future<void> _hideTemporaryChrome() async {
    if (!_temporaryChromeVisible) return;
    await _temporaryChromeController.forward();
    if (!mounted) return;
    setState(() => _temporaryChromeVisible = false);
  }

  void _showAllControlsTemporarily(
    CustomerChromeController? customerChrome,
  ) {
    _topChromeTimer?.cancel();
    customerChrome?.revealBottomNavigation();

    if (!_temporaryChromeVisible) {
      _temporaryChromeController.value = 1;
      setState(() => _temporaryChromeVisible = true);
    }

    unawaited(
      _temporaryChromeController.reverse().then((_) {
        if (mounted && _temporaryChromeVisible) {
          _scheduleTemporaryTopHide();
        }
      }),
    );
  }

  void _recordTopChromeActivity() {
    if (_temporaryChromeVisible && _temporaryChromeController.value == 0) {
      _scheduleTemporaryTopHide();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<ViewProductsController>()
        ? Get.find<ViewProductsController>()
        : Get.put(ViewProductsController());
    final location = Get.find<GlobalLocationService>();
    final customerChrome = Get.isRegistered<CustomerChromeController>()
        ? Get.find<CustomerChromeController>()
        : null;

    void openFilters() {
      Get.bottomSheet(
        ProductFilterSheet(controller: controller),
        isScrollControlled: true,
        ignoreSafeArea: false,
      );
    }

    final restoreButton = FloatingActionButton.small(
      heroTag: 'view-products-show-controls',
      tooltip: 'Show app bar and navigation',
      onPressed: () => _showAllControlsTemporarily(customerChrome),
      child: const Icon(Icons.visibility_rounded),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.success,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => customerChrome?.recordActivity(),
        child: Scaffold(
          // Paint the reserved status-bar area in the app-bar color.
          backgroundColor: AppColors.success,
          body: SafeArea(
            top: true,
            bottom: false,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.appBackgroundGradient,
              ),
              child: Stack(
                children: [
                  Obx(() {
                    final isLoading = controller.isLoading.value;
                    final sections = isLoading
                        ? <DiscoverySectionModel>[]
                        : _buildSections(controller, location);

                    return RefreshIndicator(
                      edgeOffset: _topChromeHeight,
                      onRefresh: controller.refreshData,
                      child: NestedScrollView(
                        // While dragging down, restore the product list to its
                        // first section before allowing the header to return.
                        floatHeaderSlivers: false,
                        physics: const AlwaysScrollableScrollPhysics(),
                        headerSliverBuilder: (context, innerBoxIsScrolled) {
                          return [
                            SliverPersistentHeader(
                              // Mid-page access is provided only by the restore
                              // button; normal scrolling reveals this at the top.
                              floating: false,
                              delegate: _SequentialChromeDelegate(
                                controller: controller,
                                location: location,
                                onOpenFilters: openFilters,
                              ),
                            ),
                          ];
                        },
                        body: CustomScrollView(
                          key: const PageStorageKey<String>(
                            'view-products-section-list',
                          ),
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            if (isLoading)
                              const SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(child: CircularProgressIndicator()),
                              ),
                            if (!isLoading) ...[
                              if (controller.isSearchActive.value)
                                SliverToBoxAdapter(
                                  child: _SearchPanel(controller: controller),
                                ),
                              if (controller.searchQuery.value.isNotEmpty &&
                                  controller.filteredProducts.isEmpty)
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: _NoResults(controller: controller),
                                )
                              else if (sections.isEmpty)
                                const SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: Center(
                                    child: Text(
                                      'No products match the selected filters.',
                                    ),
                                  ),
                                )
                              else
                                SliverList.builder(
                                  itemCount: sections.length,
                                  itemBuilder: (context, index) {
                                    final section = sections[index];
                                    return DiscoverySectionWidget(
                                      section: section,
                                      controller: controller,
                                      onSeeAll: () => _openAllProducts(
                                        context,
                                        controller,
                                        section,
                                      ),
                                    );
                                  },
                                ),
                              const SliverToBoxAdapter(
                                child: SizedBox(height: 96),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  if (_temporaryChromeVisible)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: AnimatedBuilder(
                        animation: _temporaryChromeController,
                        builder: (context, _) {
                          final shrinkOffset =
                              _temporaryChromeController.value * _topChromeHeight;
                          final visibleHeight =
                              (_topChromeHeight - shrinkOffset).clamp(
                            0.0,
                            _topChromeHeight,
                          ).toDouble();

                          return SizedBox(
                            height: visibleHeight,
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (_) => _recordTopChromeActivity(),
                              child: _SequentialTopChromeFrame(
                                shrinkOffset: shrinkOffset,
                                controller: controller,
                                location: location,
                                onOpenFilters: openFilters,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          floatingActionButton: customerChrome == null
              ? restoreButton
              : Obx(
                  () => Padding(
                    padding: EdgeInsets.only(
                      bottom: customerChrome.bottomNavigationVisible.value
                          ? 82
                          : 0,
                    ),
                    child: restoreButton,
                  ),
                ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        ),
      ),
    );
  }

  List<DiscoverySectionModel> _buildSections(
    ViewProductsController controller,
    GlobalLocationService location,
  ) {
    final sections = <DiscoverySectionModel>[];

    void add(
      String id,
      DiscoverySectionType type,
      String title,
      String subtitle,
      List<ProductModel> products,
    ) {
      if (products.isEmpty) return;
      sections.add(
        DiscoverySectionModel(
          id: id,
          type: type,
          title: title,
          subtitle: subtitle,
          products: products,
        ),
      );
    }

    add(
      'continue_browsing',
      DiscoverySectionType.recommended,
      'Continue Browsing',
      'Products you recently viewed',
      controller.continueBrowsingProducts,
    );
    add(
      'recommended_for_you',
      DiscoverySectionType.recommended,
      'Recommended For You',
      'Based on your searches, views and wishlist',
      controller.personalizedProducts,
    );
    add(
      'because_you_viewed',
      DiscoverySectionType.recommended,
      'Because You Viewed',
      'Similar products you may like',
      controller.becauseYouViewedProducts,
    );

    // Shopkeeper-curated placements. These come from ProductModel.categories
    // and are separate from customer-personalized recommendations above.
    add(
      'shop_recommended',
      DiscoverySectionType.recommended,
      'Recommended by Shops',
      'Products shopkeepers recommend from their shops',
      controller.productsInShopPlacement('recommended'),
    );
    add(
      'shop_newly_known',
      DiscoverySectionType.newArrivals,
      'Newly Known',
      'Products shops want customers to discover',
      controller.productsInShopPlacement('newInArea'),
    );
    add(
      'shop_trending',
      DiscoverySectionType.trending,
      'Trending in Shops',
      'Products shopkeepers say are trending in their shops',
      controller.productsInShopPlacement('trending'),
    );
    add(
      'shop_premium',
      DiscoverySectionType.premium,
      'Premium',
      'Premium products selected by shops',
      controller.productsInShopPlacement('premium'),
    );

    add(
      'nearby',
      DiscoverySectionType.nearby,
      'Products Near You',
      'Nearby first • expands when local stock is limited',
      controller.productsForDiscoverySection('nearby'),
    );
    add(
      'offers_nearby',
      DiscoverySectionType.offers,
      'Best Offers Near You',
      'Nearby offers first • expands when local stock is limited',
      controller.productsForDiscoverySection('offers_nearby'),
    );
    add(
      'new_nearby',
      DiscoverySectionType.newArrivals,
      'Recently Added Near You',
      'Nearby new arrivals first • expands when local stock is limited',
      controller.productsForDiscoverySection('new_nearby'),
    );
    add(
      'city',
      DiscoverySectionType.city,
      'Popular in Your City',
      location.city.value.isEmpty ? 'City-level products' : location.city.value,
      controller.productsForDiscoverySection('city'),
    );
    add(
      'state',
      DiscoverySectionType.state,
      'State Spotlight',
      'Products promoted across your state',
      controller.productsForDiscoverySection('state'),
    );
    add(
      'national',
      DiscoverySectionType.national,
      'National Featured',
      'Products available across India',
      controller.productsForDiscoverySection('national'),
    );

    return sections;
  }

  void _openAllProducts(
    BuildContext context,
    ViewProductsController controller,
    DiscoverySectionModel section,
  ) {
    Get.to(
      () => _SectionProductsScreen(
        section: section,
        controller: controller,
      ),
      transition: Transition.rightToLeft,
    );
  }
}

class _SequentialChromeDelegate extends SliverPersistentHeaderDelegate {
  final ViewProductsController controller;
  final GlobalLocationService location;
  final VoidCallback onOpenFilters;

  const _SequentialChromeDelegate({
    required this.controller,
    required this.location,
    required this.onOpenFilters,
  });

  @override
  double get maxExtent => kToolbarHeight;

  @override
  double get minExtent => 0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return _SequentialTopChromeFrame(
      shrinkOffset: shrinkOffset.clamp(0.0, maxExtent).toDouble(),
      controller: controller,
      location: location,
      onOpenFilters: onOpenFilters,
    );
  }

  @override
  bool shouldRebuild(covariant _SequentialChromeDelegate oldDelegate) {
    return oldDelegate.controller != controller ||
        oldDelegate.location != location;
  }
}

class _SequentialTopChromeFrame extends StatelessWidget {
  final double shrinkOffset;
  final ViewProductsController controller;
  final GlobalLocationService location;
  final VoidCallback onOpenFilters;

  const _SequentialTopChromeFrame({
    required this.shrinkOffset,
    required this.controller,
    required this.location,
    required this.onOpenFilters,
  });

  @override
  Widget build(BuildContext context) {
    final toolbarTravel = shrinkOffset.clamp(0.0, kToolbarHeight).toDouble();

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          // Category strip intentionally hidden on the Products page.
          // The original render block is kept commented for easy restoration:
          // if (shrinkOffset < 62)
          //   Positioned(
          //     top: kToolbarHeight,
          //     left: 0,
          //     right: 0,
          //     height: 62,
          //     child: _CategoryStrip(controller: controller),
          //   ),
          if (shrinkOffset < kToolbarHeight)
            Positioned(
              top: -toolbarTravel,
              left: 0,
              right: 0,
              height: kToolbarHeight,
              child: _TopToolbar(
                controller: controller,
                location: location,
                onOpenFilters: onOpenFilters,
              ),
            ),
        ],
      ),
    );
  }
}

class _TopToolbar extends StatelessWidget {
  final ViewProductsController controller;
  final GlobalLocationService location;
  final VoidCallback onOpenFilters;

  const _TopToolbar({
    required this.controller,
    required this.location,
    required this.onOpenFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.success,//.withOpacity(0.5),
      elevation: 0,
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
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.location_on,
                color: Colors.blue.shade700,
                size: 20,
              ),
              onPressed: controller.chooseLocation,
            ),
          ),
          Expanded(
            child: Obx(
              () => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${UserGlobal.instance.fullName ?? 'Guest'}! ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  GestureDetector(
                    onTap: controller.chooseLocation,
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
                          child: Text(
                            location.displayLocation.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              fontWeight: FontWeight.normal,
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
          ),
          Obx(
            () => GestureDetector(
              onTap: controller.toggleSearch,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(8),
                child: Icon(
                  controller.isSearchActive.value
                      ? Icons.search_off_outlined
                      : Icons.search,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: IconButton(
              tooltip: 'Filters',
              onPressed: onOpenFilters,
              icon: Obx(
                () => Badge(
                  isLabelVisible: controller.advancedFilters.value.isActive,
                  child: Icon(Icons.tune, color: Colors.blue.shade700),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class _SearchPanel extends StatelessWidget {
  final ViewProductsController controller;
  const _SearchPanel({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        children: [
          TextField(
            controller: controller.searchController,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (value) => controller.searchQuery.value = value.trim(),
            onSubmitted: (_) => controller.submitSearch(),
            decoration: InputDecoration(
              hintText: 'Search products, brands, categories...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: Obx(
                () => controller.searchQuery.value.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        onPressed: controller.clearSearch,
                        icon: const Icon(Icons.clear),
                      ),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          Obx(() {
            final suggestions = controller.dynamicSearchSuggestions;
            if (suggestions.isEmpty) return const SizedBox.shrink();
            return Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: suggestions
                    .map(
                      (value) => ActionChip(
                        label: Text(value, overflow: TextOverflow.ellipsis),
                        onPressed: () {
                          controller.searchController.text = value;
                          controller.searchQuery.value = value;
                          controller.submitSearch();
                        },
                      ),
                    )
                    .toList(),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  final ViewProductsController controller;
  const _CategoryStrip({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Obx(
        () => ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: ChoiceChip(
                label: const Text('All'),
                selected: controller.selectedCategoryIds.isEmpty,
                onSelected: (_) => controller.clearAllCategories(),
              ),
            ),
            ...controller.categories.map(
              (category) => Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  label: Text(category.name ?? 'Category'),
                  selected: controller.selectedCategoryIds.contains(category.categoryId),
                  onSelected: (_) => controller.toggleCategory(category.categoryId),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final ViewProductsController controller;
  const _NoResults({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 60, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              'No results for “${controller.searchQuery.value}”',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try another keyword, increase the radius, or clear some filters.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            Obx(
              () => FilledButton.icon(
                onPressed: controller.isCreatingAvailabilityAlert.value
                    ? null
                    : controller.createAvailabilityAlert,
                icon: controller.isCreatingAvailabilityAlert.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.notifications_active_outlined),
                label: const Text('Notify me when available'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionProductsScreen extends StatelessWidget {
  final DiscoverySectionModel section;
  final ViewProductsController controller;

  const _SectionProductsScreen({
    required this.section,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6f8),
      appBar: AppBar(
        title: Text(section.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: Obx(() {
        final products = controller.productsForDiscoverySection(section.id);
        final isLoading = controller.isSectionLoading(section.id);
        final canLoadMore = controller.hasMoreBackendProducts;

        if (products.isEmpty && isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (products.isEmpty) {
          return const Center(child: Text('No products available.'));
        }

        return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: .55,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final product = products[index];
                    return ProductCardV2(
                      product: product,
                      shop: controller.shopFor(product),
                      distanceKm: controller.distanceFor(product),
                    );
                  },
                  childCount: products.length,
                ),
              ),
            ),
            if (canLoadMore || isLoading)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
                  child: SizedBox(
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: isLoading
                          ? null
                          : () => controller.loadMoreSectionPage(section.id),
                      icon: isLoading
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.expand_more_rounded),
                      label: Text(isLoading ? 'Loading...' : 'Load more'),
                    ),
                  ),
                ),
              )
            else
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 22, top: 8),
                  child: Center(
                    child: Text(
                      'All available products are loaded',
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}
*/
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shopfinder/app/modules/customer/view_products_screen/product_filter_sheet.dart';
import 'package:shopfinder/app/modules/customer/view_products_screen/view_products_controller.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/product_visibility_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_colors.dart';
import '../customer_widgets/customer_chrome_controller.dart';
import '../home_product_sections/discovery_section_model.dart';
import '../home_product_sections/discovery_section_widget.dart';
import '../home_product_sections/product_card_v2.dart';

class ViewProductsScreen extends StatefulWidget {
  const ViewProductsScreen({super.key});

  @override
  State<ViewProductsScreen> createState() => _ViewProductsScreenState();
}

class _ViewProductsScreenState extends State<ViewProductsScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _chromeAnimationDuration =
  Duration(milliseconds: 360);

  static const Duration _temporaryTopDuration =
  Duration(seconds: 5);

  // Category strip is intentionally hidden on this page.
  static const double _topChromeHeight = kToolbarHeight;

  Timer? _topChromeTimer;

  late final AnimationController _temporaryChromeController;

  // Keep references outside build().
  late final ViewProductsController controller;
  late final GlobalLocationService location;

  CustomerChromeController? customerChrome;

  bool _temporaryChromeVisible = false;

  @override
  void initState() {
    super.initState();

    // ---------------------------------------------------------
    // IMPORTANT:
    // Reuse the already-created controller when returning to
    // this screen.
    //
    // If it does not exist yet, create it and keep it alive.
    // ---------------------------------------------------------
    if (Get.isRegistered<ViewProductsController>()) {
      controller = Get.find<ViewProductsController>();
    } else {
      controller = Get.put(
        ViewProductsController(),
        permanent: true,
      );
    }

    location = Get.find<GlobalLocationService>();

    customerChrome =
    Get.isRegistered<CustomerChromeController>()
        ? Get.find<CustomerChromeController>()
        : null;

    _temporaryChromeController = AnimationController(
      vsync: this,
      duration: _chromeAnimationDuration,
      value: 1,
    );
  }

  @override
  void dispose() {
    _topChromeTimer?.cancel();
    _temporaryChromeController.dispose();

    // IMPORTANT:
    // Do not delete ViewProductsController here.
    // We want the loaded products to remain cached when
    // the user leaves this screen.

    super.dispose();
  }

  void _scheduleTemporaryTopHide() {
    _topChromeTimer?.cancel();

    _topChromeTimer = Timer(
      _temporaryTopDuration,
          () {
        unawaited(_hideTemporaryChrome());
      },
    );
  }

  Future<void> _hideTemporaryChrome() async {
    if (!_temporaryChromeVisible) return;

    await _temporaryChromeController.forward();

    if (!mounted) return;

    setState(() {
      _temporaryChromeVisible = false;
    });
  }

  void _showAllControlsTemporarily() {
    _topChromeTimer?.cancel();

    customerChrome?.revealBottomNavigation();

    if (!_temporaryChromeVisible) {
      _temporaryChromeController.value = 1;

      setState(() {
        _temporaryChromeVisible = true;
      });
    }

    unawaited(
      _temporaryChromeController.reverse().then((_) {
        if (mounted && _temporaryChromeVisible) {
          _scheduleTemporaryTopHide();
        }
      }),
    );
  }

  void _recordTopChromeActivity() {
    if (_temporaryChromeVisible &&
        _temporaryChromeController.value == 0) {
      _scheduleTemporaryTopHide();
    }
  }

  void _openFilters() {
    Get.bottomSheet(
      ProductFilterSheet(
        controller: controller,
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final restoreButton = FloatingActionButton.small(
      heroTag: 'view-products-show-controls',
      tooltip: 'Show app bar and navigation',
      onPressed: _showAllControlsTemporarily,
      child: const Icon(
        Icons.visibility_rounded,
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.success,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          customerChrome?.recordActivity();
        },
        child: Scaffold(
          backgroundColor: AppColors.success,
          body: SafeArea(
            top: true,
            bottom: false,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.appBackgroundGradient,
              ),
              child: Stack(
                children: [
                  Obx(() {
                    final isLoading =
                        controller.isLoading.value;

                    // -------------------------------------------------
                    // IMPORTANT:
                    //
                    // Do NOT clear sections just because loading=true.
                    //
                    // This keeps already-loaded products visible while
                    // refreshing / revisiting this screen.
                    // -------------------------------------------------
                    final sections = _buildSections(
                      controller,
                      location,
                    );

                    // Full screen loader only when we really have
                    // nothing to show yet.
                    final showInitialLoader =
                        isLoading && sections.isEmpty;

                    return RefreshIndicator(
                      edgeOffset: _topChromeHeight,
                      onRefresh: controller.refreshData,
                      child: NestedScrollView(
                        floatHeaderSlivers: false,
                        physics:
                        const AlwaysScrollableScrollPhysics(),
                        headerSliverBuilder: (
                            context,
                            innerBoxIsScrolled,
                            ) {
                          return [
                            SliverPersistentHeader(
                              floating: false,
                              delegate:
                              _SequentialChromeDelegate(
                                controller: controller,
                                location: location,
                                onOpenFilters:
                                _openFilters,
                              ),
                            ),
                          ];
                        },
                        body: CustomScrollView(
                          key:
                          const PageStorageKey<String>(
                            'view-products-section-list',
                          ),
                          physics:
                          const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            // -----------------------------------------
                            // INITIAL LOAD ONLY
                            // -----------------------------------------
                           /* if (showInitialLoader)
                              const SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child:
                                  CircularProgressIndicator(),
                                ),
                              ),*/
                            if (showInitialLoader)
                              const SliverToBoxAdapter(
                                child: _ViewProductsSectionsSkeleton(),
                              ),

                            // -----------------------------------------
                            // DISPLAY EXISTING CONTENT
                            // -----------------------------------------
                            if (!showInitialLoader) ...[
                              if (controller
                                  .isSearchActive.value)
                                SliverToBoxAdapter(
                                  child: _SearchPanel(
                                    controller:
                                    controller,
                                  ),
                                ),

                              if (controller
                                  .searchQuery
                                  .value
                                  .isNotEmpty &&
                                  controller
                                      .filteredProducts
                                      .isEmpty)
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: _NoResults(
                                    controller:
                                    controller,
                                  ),
                                )
                              else if (sections.isEmpty)
                                const SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: Center(
                                    child: Text(
                                      'No products match the selected filters.',
                                    ),
                                  ),
                                )
                              else
                                SliverList.builder(
                                  itemCount:
                                  sections.length,
                                  itemBuilder:
                                      (context, index) {
                                    final section =
                                    sections[index];

                                    return DiscoverySectionWidget(
                                      section:
                                      section,
                                      controller:
                                      controller,
                                      onSeeAll: () {
                                        _openAllProducts(
                                          context,
                                          controller,
                                          section,
                                        );
                                      },
                                    );
                                  },
                                ),

                              const SliverToBoxAdapter(
                                child:
                                SizedBox(height: 96),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),

                  if (_temporaryChromeVisible)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: AnimatedBuilder(
                        animation:
                        _temporaryChromeController,
                        builder: (context, _) {
                          final shrinkOffset =
                              _temporaryChromeController
                                  .value *
                                  _topChromeHeight;

                          final visibleHeight =
                          (_topChromeHeight -
                              shrinkOffset)
                              .clamp(
                            0.0,
                            _topChromeHeight,
                          )
                              .toDouble();

                          return SizedBox(
                            height: visibleHeight,
                            child: Listener(
                              behavior:
                              HitTestBehavior.opaque,
                              onPointerDown: (_) {
                                _recordTopChromeActivity();
                              },
                              child:
                              _SequentialTopChromeFrame(
                                shrinkOffset:
                                shrinkOffset,
                                controller:
                                controller,
                                location: location,
                                onOpenFilters:
                                _openFilters,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),

          floatingActionButton:
          customerChrome == null
              ? restoreButton
              : Obx(
                () => Padding(
              padding:
              EdgeInsets.only(
                bottom: customerChrome!
                    .bottomNavigationVisible
                    .value
                    ? 82
                    : 0,
              ),
              child: restoreButton,
            ),
          ),

          floatingActionButtonLocation:
          FloatingActionButtonLocation.endFloat,
        ),
      ),
    );
  }

  List<DiscoverySectionModel> _buildSections(
      ViewProductsController controller,
      GlobalLocationService location,
      ) {
    final sections =
    <DiscoverySectionModel>[];

    void add(
        String id,
        DiscoverySectionType type,
        String title,
        String subtitle,
        List<ProductModel> products,
        ) {
      if (products.isEmpty) return;

      sections.add(
        DiscoverySectionModel(
          id: id,
          type: type,
          title: title,
          subtitle: subtitle,
          products: products,
        ),
      );
    }

    add(
      'continue_browsing',
      DiscoverySectionType.recommended,
      'Continue Browsing',
      'Products you recently viewed',
      controller.continueBrowsingProducts,
    );

    add(
      'recommended_for_you',
      DiscoverySectionType.recommended,
      'Recommended For You',
      'Based on your searches, views and wishlist',
      controller.personalizedProducts,
    );

    add(
      'because_you_viewed',
      DiscoverySectionType.recommended,
      'Because You Viewed',
      'Similar products you may like',
      controller.becauseYouViewedProducts,
    );

    // Shopkeeper-curated placements.
    add(
      'shop_recommended',
      DiscoverySectionType.recommended,
      'Recommended by Shops',
      'Products shopkeepers recommend from their shops',
      controller.productsInShopPlacement(
        'recommended',
      ),
    );

    add(
      'shop_newly_known',
      DiscoverySectionType.newArrivals,
      'Newly Known',
      'Products shops want customers to discover',
      controller.productsInShopPlacement(
        'newInArea',
      ),
    );

    add(
      'shop_trending',
      DiscoverySectionType.trending,
      'Trending in Shops',
      'Products shopkeepers say are trending in their shops',
      controller.productsInShopPlacement(
        'trending',
      ),
    );

    add(
      'shop_premium',
      DiscoverySectionType.premium,
      'Premium',
      'Premium products selected by shops',
      controller.productsInShopPlacement(
        'premium',
      ),
    );

    add(
      'nearby',
      DiscoverySectionType.nearby,
      'Products Near You',
      'Nearby first • expands when local stock is limited',
      controller.productsForDiscoverySection('nearby'),
    );

    add(
      'offers_nearby',
      DiscoverySectionType.offers,
      'Best Offers Near You',
      'Nearby offers first • expands when local stock is limited',
      controller.productsForDiscoverySection('offers_nearby'),
    );

    add(
      'new_nearby',
      DiscoverySectionType.newArrivals,
      'Recently Added Near You',
      'Nearby new arrivals first • expands when local stock is limited',
      controller.productsForDiscoverySection('new_nearby'),
    );

    add(
      'city',
      DiscoverySectionType.city,
      'Popular in Your City',
      location.city.value.isEmpty
          ? 'City-level products'
          : location.city.value,
      controller.productsForDiscoverySection('city'),
    );

    add(
      'state',
      DiscoverySectionType.state,
      'State Spotlight',
      'Products promoted across your state',
      controller.productsForDiscoverySection('state'),
    );

    add(
      'national',
      DiscoverySectionType.national,
      'National Featured',
      'Products available across India',
      controller.productsForDiscoverySection('national'),
    );

    return sections;
  }

  void _openAllProducts(
      BuildContext context,
      ViewProductsController controller,
      DiscoverySectionModel section,
      ) {
    Get.to(
          () => _SectionProductsScreen(
        section: section,
        controller: controller,
      ),
      transition: Transition.rightToLeft,
    );
  }
}
class _SequentialChromeDelegate extends SliverPersistentHeaderDelegate {
  final ViewProductsController controller;
  final GlobalLocationService location;
  final VoidCallback onOpenFilters;

  const _SequentialChromeDelegate({
    required this.controller,
    required this.location,
    required this.onOpenFilters,
  });

  @override
  double get maxExtent => kToolbarHeight;

  @override
  double get minExtent => 0;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    return _SequentialTopChromeFrame(
      shrinkOffset: shrinkOffset.clamp(0.0, maxExtent).toDouble(),
      controller: controller,
      location: location,
      onOpenFilters: onOpenFilters,
    );
  }

  @override
  bool shouldRebuild(covariant _SequentialChromeDelegate oldDelegate) {
    return oldDelegate.controller != controller ||
        oldDelegate.location != location;
  }
}

class _SequentialTopChromeFrame extends StatelessWidget {
  final double shrinkOffset;
  final ViewProductsController controller;
  final GlobalLocationService location;
  final VoidCallback onOpenFilters;

  const _SequentialTopChromeFrame({
    required this.shrinkOffset,
    required this.controller,
    required this.location,
    required this.onOpenFilters,
  });

  @override
  Widget build(BuildContext context) {
    final toolbarTravel =
    shrinkOffset.clamp(0.0, kToolbarHeight).toDouble();

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          if (shrinkOffset < kToolbarHeight)
            Positioned(
              top: -toolbarTravel,
              left: 0,
              right: 0,
              height: kToolbarHeight,
              child: _TopToolbar(
                controller: controller,
                location: location,
                onOpenFilters: onOpenFilters,
              ),
            ),
        ],
      ),
    );
  }
}

class _TopToolbar extends StatelessWidget {
  final ViewProductsController controller;
  final GlobalLocationService location;
  final VoidCallback onOpenFilters;

  const _TopToolbar({
    required this.controller,
    required this.location,
    required this.onOpenFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.success,
      elevation: 0,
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
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.location_on,
                color: Colors.blue.shade700,
                size: 20,
              ),
              onPressed: controller.chooseLocation,
            ),
          ),

          Expanded(
            child: Obx(
                  () => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${UserGlobal.instance.fullName ?? 'Guest'}! ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  GestureDetector(
                    onTap: controller.chooseLocation,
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
                          child: Text(
                            location.displayLocation.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                              fontWeight: FontWeight.normal,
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
          ),

          Obx(
                () => GestureDetector(
              onTap: controller.toggleSearch,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(8),
                child: Icon(
                  controller.isSearchActive.value
                      ? Icons.search_off_outlined
                      : Icons.search,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
          ),

          const SizedBox(width: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: IconButton(
              tooltip: 'Filters',
              onPressed: onOpenFilters,
              icon: Obx(
                    () => Badge(
                  isLabelVisible:
                  controller.advancedFilters.value.isActive,
                  child: Icon(
                    Icons.tune,
                    color: Colors.blue.shade700,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class _SearchPanel extends StatelessWidget {
  final ViewProductsController controller;

  const _SearchPanel({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        children: [
          TextField(
            controller: controller.searchController,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (value) {
              controller.searchQuery.value = value.trim();
            },
            onSubmitted: (_) {
              controller.submitSearch();
            },
            decoration: InputDecoration(
              hintText: 'Search products, brands, categories...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: Obx(
                    () => controller.searchQuery.value.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                  onPressed: controller.clearSearch,
                  icon: const Icon(Icons.clear),
                ),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          Obx(() {
            final suggestions =
                controller.dynamicSearchSuggestions;

            if (suggestions.isEmpty) {
              return const SizedBox.shrink();
            }

            return Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: suggestions
                    .map(
                      (value) => ActionChip(
                    label: Text(
                      value,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () {
                      controller.searchController.text = value;
                      controller.searchQuery.value = value;
                      controller.submitSearch();
                    },
                  ),
                )
                    .toList(),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  final ViewProductsController controller;

  const _CategoryStrip({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: Obx(
            () => ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: ChoiceChip(
                label: const Text('All'),
                selected:
                controller.selectedCategoryIds.isEmpty,
                onSelected: (_) {
                  controller.clearAllCategories();
                },
              ),
            ),

            ...controller.categories.map(
                  (category) => Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  label: Text(
                    category.name ?? 'Category',
                  ),
                  selected: controller.selectedCategoryIds
                      .contains(category.categoryId),
                  onSelected: (_) {
                    controller.toggleCategory(
                      category.categoryId,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final ViewProductsController controller;

  const _NoResults({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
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
              'No results for “${controller.searchQuery.value}”',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Try another keyword, increase the radius, or clear some filters.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 18),

            Obx(
                  () => FilledButton.icon(
                onPressed:
                controller.isCreatingAvailabilityAlert.value
                    ? null
                    : controller.createAvailabilityAlert,
                icon:
                controller.isCreatingAvailabilityAlert.value
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(
                  Icons.notifications_active_outlined,
                ),
                label: const Text(
                  'Notify me when available',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionProductsScreen extends StatelessWidget {
  final DiscoverySectionModel section;
  final ViewProductsController controller;

  const _SectionProductsScreen({
    required this.section,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6f8),
      appBar: AppBar(
        title: Text(section.title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: Obx(() {
        final products =
        controller.productsForDiscoverySection(
          section.id,
        );

        final isLoading =
        controller.isSectionLoading(
          section.id,
        );

        final canLoadMore =
            controller.hasMoreBackendProducts;

        if (products.isEmpty && isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (products.isEmpty) {
          return const Center(
            child: Text(
              'No products available.',
            ),
          );
        }

        return CustomScrollView(
          physics:
          const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding:
              const EdgeInsets.fromLTRB(
                8,
                10,
                8,
                6,
              ),
              sliver: SliverGrid(
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: .55,
                ),
                delegate:
                SliverChildBuilderDelegate(
                      (context, index) {
                    final product =
                    products[index];

                    return ProductCardV2(
                      product: product,
                      shop:
                      controller.shopFor(
                        product,
                      ),
                      distanceKm:
                      controller.distanceFor(
                        product,
                      ),
                    );
                  },
                  childCount:
                  products.length,
                ),
              ),
            ),

            if (canLoadMore || isLoading)
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                  const EdgeInsets.fromLTRB(
                    12,
                    8,
                    12,
                    18,
                  ),
                  child: SizedBox(
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: isLoading
                          ? null
                          : () {
                        controller
                            .loadMoreSectionPage(
                          section.id,
                        );
                      },
                      icon: isLoading
                          ? const SizedBox(
                        width: 17,
                        height: 17,
                        child:
                        CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                          : const Icon(
                        Icons.expand_more_rounded,
                      ),
                      label: Text(
                        isLoading
                            ? 'Loading...'
                            : 'Load more',
                      ),
                    ),
                  ),
                ),
              )
            else
              const SliverToBoxAdapter(
                child: Padding(
                  padding:
                  EdgeInsets.only(
                    bottom: 22,
                    top: 8,
                  ),
                  child: Center(
                    child: Text(
                      'All available products are loaded',
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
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
          // =====================================================
          // HEADER
          // Same area as:
          // Newly Known
          // Products shops want customers to discover
          // See all
          // =====================================================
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
                        // Section title
                        Container(
                          width: 155,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Subtitle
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

                // "See all" placeholder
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

          // =====================================================
          // PRODUCTS AREA
          // =====================================================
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
            // =====================================================
            // PRODUCT IMAGE
            // =====================================================
            Container(
              width: double.infinity,
              height: 205,
              color: Colors.white,
            ),

            // =====================================================
            // PRODUCT DETAILS
            // =====================================================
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
                    // Name first line
                    Container(
                      width: 145,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Name second line
                    Container(
                      width: 105,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const SizedBox(height: 9),

                    // Brand
                    Container(
                      width: 75,
                      height: 11,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    const Spacer(),

                    // Price area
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

                    // Distance + stock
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
            // + button circle
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),

            const SizedBox(height: 26),

            // Load more
            Container(
              width: 92,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
            ),

            const SizedBox(height: 12),

            // Load next 20
            Container(
              width: 105,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            const SizedBox(height: 7),

            // products
            Container(
              width: 65,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            const SizedBox(height: 18),

            // 1/3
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