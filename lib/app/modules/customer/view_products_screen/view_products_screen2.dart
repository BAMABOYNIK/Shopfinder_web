/*mport 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/product_visibility_model.dart';
import '../../../data/services/customer_global_location_service.dart';
import '../../../data/services/user_global.dart';
import '../home_product_sections/discovery_section_model.dart';
import '../home_product_sections/discovery_section_widget.dart';
import '../home_product_sections/product_card_v2.dart';
import 'product_filter_sheet.dart';
import 'view_products_controller.dart';

class ViewProductsScreen extends StatelessWidget {
  const ViewProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<ViewProductsController>()
        ? Get.find<ViewProductsController>()
        : Get.put(ViewProductsController());
    final location = Get.find<GlobalLocationService>();

    return Scaffold(
      backgroundColor: const Color(0xfff4f6f8),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        titleSpacing: 16,
        title: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${UserGlobal.instance.username ?? UserGlobal.instance.fullName ?? 'Customer'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              GestureDetector(
                onTap: controller.chooseLocation,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 13),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        location.displayLocation.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down, size: 15),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: controller.isSearchActive.value ? 'Close search' : 'Search',
              onPressed: controller.toggleSearch,
              icon: Icon(controller.isSearchActive.value ? Icons.close : Icons.search),
            ),
          ),
          IconButton(
            tooltip: 'Filters',
            onPressed: () => Get.bottomSheet(
              ProductFilterSheet(controller: controller),
              isScrollControlled: true,
              ignoreSafeArea: false,
            ),
            icon: Obx(
              () => Badge(
                isLabelVisible: controller.advancedFilters.value.isActive,
                child: const Icon(Icons.tune),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final sections = _buildSections(controller, location);

        return RefreshIndicator(
          onRefresh: controller.refreshData,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (controller.isSearchActive.value)
                SliverToBoxAdapter(child: _SearchPanel(controller: controller)),
              SliverToBoxAdapter(child: _CategoryStrip(controller: controller)),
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
                    child: Text('No products match the selected filters.'),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: sections.length,
                  itemBuilder: (context, index) {
                    final section = sections[index];
                    return SizedBox(
                      height: MediaQuery.sizeOf(context).height * .76,
                      child: DiscoverySectionWidget(
                        section: section,
                        controller: controller,
                        onSeeAll: () => _openAllProducts(
                          context,
                          controller,
                          section,
                        ),
                      ),
                    );
                  },
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ],
          ),
        );
      }),
    );
  }

  List<DiscoverySectionModel> _buildSections(
    ViewProductsController controller,
    GlobalLocationService location,
  ) {
    final sections = <DiscoverySectionModel>[];

    void add(
      DiscoverySectionType type,
      String title,
      String subtitle,
      List<ProductModel> products,
    ) {
      if (products.isEmpty) return;
      sections.add(
        DiscoverySectionModel(
          type: type,
          title: title,
          subtitle: subtitle,
          products: products,
        ),
      );
    }

    add(
      DiscoverySectionType.recommended,
      'Continue Browsing',
      'Products you recently viewed',
      controller.continueBrowsingProducts,
    );
    add(
      DiscoverySectionType.recommended,
      'Recommended For You',
      'Based on your searches, views and wishlist',
      controller.personalizedProducts,
    );
    add(
      DiscoverySectionType.recommended,
      'Because You Viewed',
      'Similar products you may like',
      controller.becauseYouViewedProducts,
    );
    add(
      DiscoverySectionType.nearby,
      'Products Near You',
      'Nearby first • expands when local stock is limited',
      controller.productsForDiscoverySection('nearby'),
    );
    add(
      DiscoverySectionType.offers,
      'Best Offers Near You',
      'Nearby offers first • expands when local stock is limited',
      controller.productsForDiscoverySection('offers_nearby'),
    );
    add(
      DiscoverySectionType.newArrivals,
      'New in Your Area',
      'Recently listed products',
      controller.productsForDiscoverySection('new_nearby'),
    );
    add(
      DiscoverySectionType.recommended,
      'Featured by Shop Owners',
      'Recommended and promoted products',
      controller.getPromotedProducts(),
    );
    add(
      DiscoverySectionType.city,
      'Popular in Your City',
      location.city.value.isEmpty ? 'City-level products' : location.city.value,
      controller.productsForDiscoverySection('city'),
    );
    add(
      DiscoverySectionType.state,
      'State Spotlight',
      'Products promoted across your state',
      controller.productsForDiscoverySection('state'),
    );
    add(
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
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: section.products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final product = section.products[index];
          return SizedBox(
            height: 132,
            child: ProductCardV2(
              product: product,
              shop: controller.shopFor(product),
              distanceKm: controller.distanceFor(product),
            ),
          );
        },
      ),
    );
  }
}
*/