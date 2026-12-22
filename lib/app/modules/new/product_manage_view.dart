import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/product_model.dart';
import '../../utils/app_colors.dart';

/// Call this from visibility icon's onTap:
///   onTap: () => ProductDetailDialog.show(context, p, shop),
class ProductDetailDialog extends StatelessWidget {
  final ProductModel product;
  final dynamic shop;

  const ProductDetailDialog({
    super.key,
    required this.product,
    required this.shop,
  });

  static void show(BuildContext context, ProductModel product, dynamic shop) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (_) => ProductDetailDialog(product: product, shop: shop),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSpecial = product.isSpecialItem == true;
    final screenW = MediaQuery.of(context).size.width;
    final dialogW = screenW > 700 ? 640.0 : screenW * 0.94;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: dialogW,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 32,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(context, isSpecial),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 18),

                      // ── Product card (image + name)
                      _buildProductCard(isSpecial),
                      const SizedBox(height: 18),

                      // ── Gallery images (if any)
                      if (product.galleryImages != null &&
                          product.galleryImages!.isNotEmpty) ...[
                        _sectionTitle('Gallery', Icons.photo_library_outlined),
                        const SizedBox(height: 10),
                        _buildGallery(),
                        const SizedBox(height: 18),
                      ],

                      // ── Product Info
                      _sectionTitle('Product Info', Icons.inventory_2_outlined),
                      const SizedBox(height: 10),
                      _infoGrid([
                        _InfoItem('Product ID', product.productId, Icons.tag),
                        _InfoItem('Category', product.categoryId ?? '-', Icons.category_outlined),
                        _InfoItem('Status', isSpecial ? 'Special ⭐' : 'Normal', Icons.star_outline),
                        _InfoItem('Created', _formatDate(product.createdAt), Icons.calendar_today_outlined),
                        _InfoItem('Updated', _formatDate(product.updatedAt), Icons.update_outlined),
                        if (product.categories != null && product.categories!.isNotEmpty)
                          _InfoItem('All Categories', product.categories!.join(', '), Icons.list_alt_outlined),
                      ]),
                      const SizedBox(height: 18),

                      // ── Shop Info
                      _sectionTitle('Shop Info', Icons.store_outlined),
                      const SizedBox(height: 10),
                      _infoGrid([
                        _InfoItem('Shop Name', shop?.shopName ?? '-', Icons.store_outlined),
                        _InfoItem('Shop ID', product.shopId ?? '-', Icons.badge_outlined),
                        _InfoItem(
                          'Email',
                          (shop?.email?.toString().isNotEmpty == true) ? shop!.email! : 'N/A',
                          Icons.email_outlined,
                        ),
                        _InfoItem('Phone', shop?.shopPhone ?? '-', Icons.phone_outlined),
                      ]),
                      const SizedBox(height: 18),




                      // ── Attributes Side by Side (2 Columns) ←←← Yahan daal do
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // General Attributes
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _sectionTitle('General Attributes', Icons.tune_outlined),
                                const SizedBox(height: 10),
                                _buildAttributesSection(
                                  product.generalAttributes ?? {},
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Category Specific Attributes
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _sectionTitle('Category Attributes', Icons.label_outline),
                                const SizedBox(height: 10),
                                _buildAttributesSection(
                                  product.categorySpecificAttributes ?? {},
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // ── Close button
                      _buildCloseButton(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, bool isSpecial) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.mainGradient),
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Product Details',
              style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ),
          if (isSpecial)
            Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.25),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.withOpacity(0.6)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 13),
                  SizedBox(width: 4),
                  Text('SPECIAL', style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Product image + name card ─────────────────────────────────────────────
  Widget _buildProductCard(bool isSpecial) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildMainImage(),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.productName ?? 'No Name',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                if (product.description != null) ...[
                  const SizedBox(height: 4),
                  Text(product.description!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 6),
                _copyChip(product.productId),
                const SizedBox(height: 6),
                _specialBadge(isSpecial),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainImage() {
    Widget placeholder = Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: 2),
      ),
      child: const Icon(Icons.inventory_2_outlined, color: Colors.grey, size: 28),
    );

    if (product.mainImage == null || product.mainImage!.isEmpty) return placeholder;

    return ClipOval(
      child: StableNetworkImage(
        product.mainImage!,
        width: 72,
        height: 72,
        fit: BoxFit.cover,
        frameBuilder: (_, child, frame, sync) => (sync || frame != null) ? child : placeholder,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : Stack(alignment: Alignment.center, children: [
          placeholder,
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
          ),
        ]),
        errorBuilder: (_, __, ___) => Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(color: Colors.red[50], shape: BoxShape.circle),
          child: const Icon(Icons.broken_image_rounded, color: Colors.redAccent, size: 28),
        ),
      ),
    );
  }

  // ─── Gallery ───────────────────────────────────────────────────────────────
  Widget _buildGallery() {
    final images = product.galleryImages!;
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: StableNetworkImage(
              images[i],
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.broken_image_rounded, color: Colors.redAccent),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Dynamic Attributes Section ────────────────────────────────────────────
  // Handles: String, num, bool, List, Map — sab kuch automatically
  Widget _buildAttributesSection(Map<String, dynamic> attrs) {
    if (attrs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'N/A',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    final entries = attrs.entries.toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(entries.length, (i) {
          final e = entries[i];
          final isLast = i == entries.length - 1;
          final isList = e.value is List;
          final isMap = e.value is Map;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: isList
                    ? _buildListAttribute(e.key, e.value as List)
                    : isMap
                    ? _buildMapAttribute(e.key, e.value as Map)
                    : _buildSimpleAttribute(e.key, _formatAttrValue(e.value)),
              ),
              if (!isLast) const Divider(height: 1, color: AppColors.border),
            ],
          );
        }),
      ),
    );
  }
  // key: value  (String / num / bool)
  Widget _buildSimpleAttribute(String key, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 150,
          child: Text(
            _formatKey(key),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  // key: [chip, chip, chip]
  Widget _buildListAttribute(String key, List values) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatKey(key),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: values.map((v) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withOpacity(0.2)),
              ),
              child: Text(
                v.toString(),
                style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // key: { subKey: val, subKey: val }
  Widget _buildMapAttribute(String key, Map map) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatKey(key),
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 7),
        ...map.entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              const SizedBox(width: 12),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.5), shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                '${_formatKey(e.key.toString())}: ',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              Expanded(
                child: Text(
                  _formatAttrValue(e.value),
                  style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  // ─── Info grid (2 columns) ─────────────────────────────────────────────────
  Widget _infoGrid(List<_InfoItem> items) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 3.0,
      children: items.map(_infoTile).toList(),
    );
  }

  Widget _infoTile(_InfoItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(item.icon, size: 14, color: AppColors.primary.withOpacity(0.7)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(item.label,
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                const SizedBox(height: 1),
                Text(item.value,
                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────
  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            gradient: AppColors.mainGradient,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: 0.3)),
      ],
    );
  }

  Widget _copyChip(String text) {
    return GestureDetector(
      onTap: () => Clipboard.setData(ClipboardData(text: text)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.copy, size: 11, color: AppColors.primary.withOpacity(0.7)),
            const SizedBox(width: 4),
            Text(text,
                style: TextStyle(fontSize: 11, color: AppColors.primary.withOpacity(0.85), fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _specialBadge(bool isSpecial) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isSpecial ? const Color(0xFFFEF3C7) : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isSpecial ? 'SPECIAL' : 'NORMAL',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: isSpecial ? const Color(0xFFB45309) : AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildCloseButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () => Navigator.of(context).pop(),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 13),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: const Text('Close', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
      ),
    );
  }

  /// camelCase / snake_case → "Nice Label"
  String _formatKey(String key) {
    String s = key.replaceAll('_', ' ');
    s = s.replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}');
    return s.isEmpty ? key : s[0].toUpperCase() + s.substring(1);
  }

  String _formatAttrValue(dynamic val) {
    if (val == null) return '-';
    if (val.toString().isEmpty) return 'N/A';
    if (val is bool) return val ? 'Yes' : 'No';
    if (val is List) return val.join(', ');
    if (val is Map) return val.entries.map((e) => '${e.key}: ${e.value}').join(', ');
    return val.toString();
  }

  String _formatDate(dynamic createdAt) {
    try {
      DateTime date = createdAt is DateTime ? createdAt : (createdAt as dynamic).toDate();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return '-';
    }
  }
}

class _InfoItem {
  final String label;
  final String value;
  final IconData icon;
  const _InfoItem(this.label, this.value, this.icon);
}