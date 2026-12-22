import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/modules/new/product_manage_view.dart';

import '../../data/models/product_model.dart';
import '../../utils/app_colors.dart';
import 'product_manage_controller.dart';

class ProductManagementView extends StatelessWidget {
  ProductManagementView({super.key});

  final controller = Get.put(ProductController());

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          _buildGradientHeader(context),
          _buildStatsCards(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (controller.filteredProducts.isEmpty) {
                return _buildEmptyState();
              }
              return LayoutBuilder(
                builder: (context, constraints) {
                  return constraints.maxWidth > 800
                      ? _buildDesktopTable()
                      : _buildMobileList();
                },
              );
            }),
          ),
          SizedBox(width: double.infinity, child: _buildPagination()),
        ],
      ),
    );
  }

  // ─── HEADER ─────────────────────────────────────────────────────────────────
  Widget _buildGradientHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.mainGradient),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 620;
          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product Management',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                _buildSearchBar(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildSpecialFilter()),
                    const SizedBox(width: 8),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              const Expanded(
                child: Text(
                  'Product Management',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              SizedBox(width: 240, child: _buildSearchBar()),
              const SizedBox(width: 10),
              _buildSpecialFilter(),
              const SizedBox(width: 8),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Obx(
      () => TextField(
        onChanged: (val) => controller.searchQuery.value = val,
        controller: controller.searchController,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(
            color: Colors.white.withOpacity(0.6),
            fontSize: 13,
          ),
          prefixIcon: Icon(
            Icons.search,
            color: Colors.white.withOpacity(0.7),
            size: 18,
          ),
          suffixIcon:
              controller.searchQuery.value.isNotEmpty
                  ? GestureDetector(
                    onTap: controller.clearSearch,
                    child: Container(
                      margin: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  )
                  : null,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 14,
          ),
          filled: true,
          fillColor: Colors.white.withOpacity(0.15),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildSpecialFilter() {
    return Obx(
      () => _filterDropdown<String>(
        value: controller.selectedFilter.value,
        items: const [
          DropdownMenuItem(value: 'all', child: Text('All Products')),
          DropdownMenuItem(value: 'special', child: Text('Special')),
          DropdownMenuItem(value: 'normal', child: Text('Normal')),
        ],
        onChanged: (val) => controller.selectedFilter.value = val!,
      ),
    );
  }



  Widget _filterDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          dropdownColor: const Color(0xFF1E40AF),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: Colors.white,
            size: 18,
          ),
          isDense: true,
        ),
      ),
    );
  }

  // ─── STATS CARDS ────────────────────────────────────────────────────────────
  Widget _buildStatsCards() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final isNarrow = constraints.maxWidth < 500;
          final cards = [
            _statCard(
              'Total Products',
              controller.totalProducts.value,
              AppColors.primary,
              Icons.inventory_2_outlined,
            ),
            _statCard(
              'Today',
              controller.todayProducts.value,
              AppColors.success,
              Icons.today_outlined,
            ),
            _statCard(
              'This Week',
              controller.weekProducts.value,
              AppColors.secondary,
              Icons.date_range_outlined,
            ),
            _statCard(
              'Last 30 Days',
              controller.monthProducts.value,
              const Color(0xFF8B5CF6),
              Icons.calendar_month_outlined,
            ),
          ];
          if (isNarrow) {
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 10),
                    Expanded(child: cards[1]),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: cards[2]),
                    const SizedBox(width: 10),
                    Expanded(child: cards[3]),
                  ],
                ),
              ],
            );
          }
          return Row(children: cards.map((c) => Expanded(child: c)).toList());
        },
      ),
    );
  }

  Widget _statCard(String title, int value, Color color, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── DESKTOP TABLE ──────────────────────────────────────────────────────────
  static const List<_ColDef> _cols = [
    _ColDef('#', 50),
    _ColDef('View', 100),
    _ColDef('Product Detail', 220),
    _ColDef('Product ID', 140),
    _ColDef('Shop Name', 140),
    _ColDef('Shop Email', 140),
    _ColDef('Shop Contact', 140),
    _ColDef('Category', 140),
    _ColDef('Special', 100),
    _ColDef('Created', 120),
    _ColDef('Actions', 160),
  ];

  Widget _buildDesktopTable() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            children: [
              Expanded(
                child: Obx(() {
                  final products = controller.paginatedProducts;
                  return _SyncedScrollBody(
                    columns: _cols,
                    products: products,
                    controller: controller,
                    avatarBuilder: _avatar,
                    specialBadgeBuilder: _specialBadge,
                    formatDate: _formatDate,
                    actionBtnBuilder: _actionBtn,
                    overflowText: _overflowText,
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── HELPERS ────────────────────────────────────────────────────────────────
  Widget _overflowText(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }

  // ─── MOBILE LIST ────────────────────────────────────────────────────────────
  Widget _buildMobileList() {
    return Obx(() {
      final products = controller.paginatedProducts;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: products.length,
              separatorBuilder:
                  (_, __) => const Divider(height: 1, color: AppColors.border),
              itemBuilder: (_, i) {
                final p = products[i];
                final globalIndex =
                    (controller.currentPage.value - 1) * controller.pageSize +
                    i;

                return Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _avatar(p.productName, globalIndex),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.productName ?? 'No Name',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 15,
                                  ),
                                ),
                                if (p.description != null)
                                  Text(
                                    p.description!,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                Text(
                                  "ID: ${p.productId}",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _specialBadge(p.isSpecialItem),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _mobileRow(Icons.store_outlined, p.shopId ?? '-'),
                      _mobileRow(Icons.category_outlined, p.categoryId ?? '-'),
                      _mobileRow(
                        Icons.calendar_today,
                        _formatDate(p.createdAt),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _specialBadge(p.isSpecialItem),
                          const Spacer(),
                          _actionBtn(
                            icon: Icons.edit_outlined,
                            color: AppColors.primary,
                            tooltip: 'Edit',
                            onTap: () => controller.onEditProduct(p),
                          ),
                          const SizedBox(width: 6),
                          _actionBtn(
                            icon:
                                p.isSpecialItem == true
                                    ? Icons.star
                                    : Icons.star_border,
                            color:
                                p.isSpecialItem == true
                                    ? Colors.orange
                                    : Colors.grey,
                            tooltip:
                                p.isSpecialItem == true
                                    ? 'Remove Special'
                                    : 'Mark Special',
                            onTap: () => controller.toggleSpecial(p),
                          ),
                          const SizedBox(width: 6),
                          _actionBtn(
                            icon: Icons.delete_outline,
                            color: AppColors.error,
                            tooltip: 'Delete',
                            onTap: () => controller.onDeleteProduct(p),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
    });
  }

  Widget _mobileRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ─── PAGINATION ─────────────────────────────────────────────────────────────
  Widget _buildPagination() {
    return Obx(() {
      final total = controller.filteredProducts.length;
      final totalPages = controller.totalPages;
      final cur = controller.currentPage.value;

      final startItem = total == 0 ? 0 : (cur - 1) * controller.pageSize + 1;
      final endItem = (cur * controller.pageSize).clamp(0, total);

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: AppColors.cardBg,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          children: [
            Text(
              total == 0
                  ? 'No results'
                  : 'Showing $startItem–$endItem of $total products',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            _paginationButtons(cur, totalPages),
          ],
        ),
      );
    });
  }

  // Copy _paginationButtons, _buildPageNumbers, _pageBtn from your UserManagementView (same code)

  Widget _paginationButtons(int cur, int totalPages) {
    final pages = _buildPageNumbers(cur, totalPages);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          const SizedBox(width: 4),

          _pageBtn(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.chevron_left, size: 16),
                SizedBox(width: 2),
                Text('Prev', style: TextStyle(fontSize: 12)),
              ],
            ),
            onTap:
                cur > 1 ? () => controller.currentPage.value = cur - 1 : null,
            enabled: cur > 1,
          ),

          const SizedBox(width: 6),

          ...pages.map((p) {
            if (p == null) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '…',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _pageBtn(
                child: Text(
                  '$p',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: p == cur ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                onTap: () => controller.currentPage.value = p,
                isActive: p == cur,
                enabled: true,
              ),
            );
          }),

          const SizedBox(width: 6),

          _pageBtn(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text('Next', style: TextStyle(fontSize: 12)),
                SizedBox(width: 2),
                Icon(Icons.chevron_right, size: 16),
              ],
            ),
            onTap:
                cur < totalPages
                    ? () => controller.currentPage.value = cur + 1
                    : null,
            enabled: cur < totalPages,
          ),

          const SizedBox(width: 8),
        ],
      ),
    );
  }

  List<int?> _buildPageNumbers(int cur, int total) {
    if (total <= 7) return List.generate(total, (i) => i + 1);
    final List<int?> pages = [1];
    if (cur > 3) pages.add(null);
    for (
      int p = (cur - 1).clamp(2, total - 1);
      p <= (cur + 1).clamp(2, total - 1);
      p++
    ) {
      pages.add(p);
    }
    if (cur < total - 2) pages.add(null);
    pages.add(total);
    return pages;
  }

  Widget _pageBtn({
    required Widget child,
    VoidCallback? onTap,
    bool isActive = false,
    required bool enabled,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minWidth: 32),
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Center(
          child: DefaultTextStyle(
            style: TextStyle(
              color:
                  !enabled
                      ? AppColors.textSecondary.withOpacity(0.4)
                      : isActive
                      ? Colors.white
                      : AppColors.textPrimary,
              fontSize: 13,
            ),
            child: IconTheme(
              data: IconThemeData(
                color:
                    !enabled
                        ? AppColors.textSecondary.withOpacity(0.4)
                        : isActive
                        ? Colors.white
                        : AppColors.textPrimary,
                size: 16,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  // ─── SHARED HELPERS ─────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 56,
            color: AppColors.textSecondary.withOpacity(0.4),
          ),
          const SizedBox(height: 12),
          const Text(
            'No products found',
            style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try adjusting your search or filters',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _avatar(String? name, int index) {
    const colors = [
      [Color(0xFFEFF6FF), Color(0xFF1D4ED8)],
      [Color(0xFFECFDF5), Color(0xFF065F46)],
      [Color(0xFFFDF4FF), Color(0xFF7E22CE)],
      [Color(0xFFFFF7ED), Color(0xFFC2410C)],
      [Color(0xFFFEF2F2), Color(0xFF991B1B)],
      [Color(0xFFF0FDF4), Color(0xFF166534)],
    ];
    final pair = colors[index % colors.length];
    final initials = _initials(name);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: pair[0], shape: BoxShape.circle),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: pair[1],
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  String _initials(String? name) {
    if (name == null || name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name[0].toUpperCase();
  }

  Widget _specialBadge(bool? isSpecial) {
    final special = isSpecial == true;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: special ? const Color(0xFFFEF3C7) : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        special ? 'SPECIAL' : 'NORMAL',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: special ? const Color(0xFFB45309) : AppColors.textSecondary,
        ),
      ),
    );
  }

  String _formatDate(dynamic createdAt) {
    try {
      DateTime date =
          createdAt is DateTime ? createdAt : (createdAt as dynamic).toDate();
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year.toString().substring(2)}';
    } catch (_) {
      return '-';
    }
  }
}

// ─── COLUMN DEFINITION ────────────────────────────────────────────────────────
class _ColDef {
  final String label;
  final double width;
  const _ColDef(this.label, this.width);
}

// ─── SYNCED SCROLL BODY (Adapted for Product) ────────────────────────────────
class _SyncedScrollBody extends StatefulWidget {
  final List<_ColDef> columns;
  final List<ProductModel> products;
  final ProductController controller;
  final Widget Function(String?, int) avatarBuilder;
  final Widget Function(bool?) specialBadgeBuilder;
  final String Function(dynamic) formatDate;
  final Widget Function({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  })
  actionBtnBuilder;
  final Widget Function(String) overflowText;

  const _SyncedScrollBody({
    required this.columns,
    required this.products,
    required this.controller,
    required this.avatarBuilder,
    required this.specialBadgeBuilder,
    required this.formatDate,
    required this.actionBtnBuilder,
    required this.overflowText,
  });

  @override
  State<_SyncedScrollBody> createState() => _SyncedScrollBodyState();
}

class _SyncedScrollBodyState extends State<_SyncedScrollBody> {
  late final ScrollController _hScroll;
  late final ScrollController _hHeader;

  @override
  void initState() {
    super.initState();
    _hScroll = ScrollController();
    _hHeader = ScrollController();
    _hScroll.addListener(() {
      if (_hHeader.hasClients && _hHeader.offset != _hScroll.offset) {
        _hHeader.jumpTo(_hScroll.offset);
      }
    });
  }

  @override
  void dispose() {
    _hScroll.dispose();
    _hHeader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ScrollSync(
      headerController: _hHeader,
      child: Column(
        children: [
          _buildSyncedHeader(),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: SingleChildScrollView(
                controller: _hScroll,
                scrollDirection: Axis.horizontal,
                child: _buildRows(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncedHeader() {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: SingleChildScrollView(
        controller: _hHeader,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(

          children: widget.columns.map((col) => _headerCell(col)).toList(),
        ),
      ),
    );
  }

  Widget _headerCell(_ColDef col) {
    return Container(
      width: col.width,
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.border),
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: Center(
        child: Text(
          col.label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }

  Widget _buildRows() {
    final ctrl = widget.controller;
    return Column(
      children: List.generate(widget.products.length, (i) {
        final p = widget.products[i];
        final gIdx = (ctrl.currentPage.value - 1) * ctrl.pageSize + i;
        final isEven = i % 2 == 0;
        final shop = ctrl.getShop(p.shopId);

        return Container(
          color: isEven ? Colors.white : const Color(0xFFFAFAFC),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _cell(
                Text(
                  '${gIdx + 1}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                50,
              ),

              _cell(
                Center(
                  child: widget.actionBtnBuilder(
                    icon: Icons.visibility_outlined,
                    color: Colors.blue,
                    tooltip: 'View Product',
                    onTap: () => ProductDetailDialog.show(context, p, shop),
                  ),
                ),
                100,
              ),
              _cell(
                Row(
                  children: [
                    _cell(
                      _buildMainImage(p.mainImage),
                      90,
                      alignment: Alignment.center,
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            p.productName ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (p.description != null)
                            Text(
                              p.description!,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                220,
              ),
              _cell(
                widget.overflowText(p.productId ?? '-'),
                140,
                alignment: Alignment.center,
              ),
              _cell(
                widget.overflowText(shop!.shopName ?? '-'),
                140,
                alignment: Alignment.center,
              ),
              _cell(
                widget.overflowText(
                  (shop.email!.toString().isNotEmpty) ? shop.email! : "N/A",
                ),
                140,
                alignment: Alignment.centerLeft,
              ),
              _cell(
                widget.overflowText(shop!.shopPhone ?? '-'),
                140,
                alignment: Alignment.centerLeft,
              ),
              _cell(
                widget.overflowText(p.categoryId ?? '-'),
                140,
                alignment: Alignment.centerLeft,
              ),
              _cell(
                widget.specialBadgeBuilder(p.isSpecialItem),
                100,
                alignment: Alignment.centerLeft,
              ),
              _cell(
                widget.overflowText(widget.formatDate(p.createdAt)),
                120,
                alignment: Alignment.centerLeft,
              ),
              _cell(
                Row(
                  children: [
                    widget.actionBtnBuilder(
                      icon: Icons.edit_outlined,
                      color: AppColors.primary,
                      tooltip: 'Edit',
                      onTap: () => ctrl.onEditProduct(p),
                    ),
                    const SizedBox(width: 6),
                    widget.actionBtnBuilder(
                      icon:
                          p.isSpecialItem == true
                              ? Icons.star
                              : Icons.star_border,
                      color:
                          p.isSpecialItem == true
                              ? Colors.orange
                              : AppColors.textSecondary,
                      tooltip:
                          p.isSpecialItem == true
                              ? 'Remove Special'
                              : 'Mark Special',
                      onTap: () => ctrl.toggleSpecial(p),
                    ),
                    const SizedBox(width: 6),
                    widget.actionBtnBuilder(
                      icon: Icons.delete_outline,
                      color: AppColors.error,
                      tooltip: 'Delete',
                      onTap: () => ctrl.onDeleteProduct(p),
                    ),
                  ],
                ),
                160,
                alignment: Alignment.center,
              ),
            ],
          ),
        );
      }),
    );
  }

  // ─── Circular Main Image with Placeholder ─────────────────────────────────
  Widget _buildMainImage(String? imageUrl) {
    // Default placeholder (shown immediately)
    Widget placeholder = Container(
      width: 45,
      height: 45,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.inventory_2_outlined,
        color: Colors.grey,
        size: 22,
      ),
    );

    if (imageUrl == null || imageUrl.isEmpty) {
      return placeholder;
    }

    return ClipOval(
      child: StableNetworkImage(
        imageUrl,
        width: 45,
        height: 45,
        fit: BoxFit.cover,
        // Show placeholder until image starts loading
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return frame == null ? placeholder : child;
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child; // Image loaded successfully
          }
          // While loading → show circular progress on top of placeholder
          return Stack(
            alignment: Alignment.center,
            children: [
              placeholder,
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.blueGrey,
                ),
              ),
            ],
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: Colors.red[50],
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.broken_image_rounded,
              color: Colors.redAccent,
              size: 22,
            ),
          );
        },
      ),
    );
  }

  Widget _cell(
    Widget child,
    double width, {
    Alignment alignment = Alignment.centerLeft,
  }) {
    return Container(
      width: width,
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)),right: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      alignment: alignment,
      child: Center(child: child),
    );
  }
}

// ─── SCROLL SYNC ─────────────────────────────────────────────────────────────
class _ScrollSync extends InheritedWidget {
  final ScrollController headerController;
  const _ScrollSync({required this.headerController, required super.child});

  static _ScrollSync? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ScrollSync>();

  @override
  bool updateShouldNotify(_ScrollSync old) => false;
}
