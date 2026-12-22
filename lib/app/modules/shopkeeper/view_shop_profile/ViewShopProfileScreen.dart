import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/services/shop_global.dart';
import 'package:shopfinder/app/data/services/user_global.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import 'edit_shop_profile_screen.dart';

class ViewShopProfileScreen extends StatefulWidget {
  const ViewShopProfileScreen({Key? key}) : super(key: key);

  @override
  State<ViewShopProfileScreen> createState() => _ViewShopProfileScreenState();
}

class _ViewShopProfileScreenState extends State<ViewShopProfileScreen> {
  Future<void> _openEditProfile() async {
    final changed = await Get.to<bool>(() => const EditShopProfileScreen());
    if (changed == true && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopGlobal.instance;
    final user = UserGlobal.instance;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          // App Bar with gradient
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            backgroundColor: AppColors.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeaderSection(shop, user),
            ),
            leading: IconButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: Icon(Icons.arrow_back_ios, color: Colors.white),
            ),
            title: const Text(
              "My Shop Profile",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            actions: [
              IconButton(
                tooltip: "Edit shop profile",
                onPressed: _openEditProfile,
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
              ),
              const SizedBox(width: 6),
            ],
          ),

          // Main Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Cards Row
                  _buildStatusCards(shop),

                  const SizedBox(height: 10),

                  // Shop Details Section
                  _buildSectionHeader("Shop Details", Icons.info_outline),
                  const SizedBox(height: 10),
                  _buildShopDetailsCard(shop),

                  const SizedBox(height: 10),

                  // Contact Section
                  _buildSectionHeader(
                    "Contact Information",
                    Icons.contact_phone_outlined,
                  ),
                  const SizedBox(height: 10),
                  _buildContactSection(shop),

                  const SizedBox(height: 10),

                  // Address Section
                  if (shop.address != null) ...[
                    _buildSectionHeader("Location", Icons.location_on_outlined),
                    const SizedBox(height: 10),
                    _buildAddressCard(shop),
                    const SizedBox(height: 10),
                  ],

                  // Gallery Section
                  if (shop.shopImages != null &&
                      shop.shopImages!.isNotEmpty) ...[
                    _buildSectionHeader(
                      "Shop Gallery",
                      Icons.photo_library_outlined,
                    ),
                    const SizedBox(height: 10),
                    _buildGallerySection(shop),
                    const SizedBox(height: 40),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Header Section with Shop Logo and Name
  Widget _buildHeaderSection(ShopGlobal shop, UserGlobal user) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 50),

            // Shop Logo with shadow
            Hero(
              tag: 'shop_logo',
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 55,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 52,
                    backgroundColor: Colors.grey.shade100,
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: shop.shopLogo ?? '',
                        placeholder:
                            (_, __) => Container(
                              color: Colors.white,
                              child: Icon(
                                Icons.store_rounded,
                                size: 50,
                                color: AppColors.primary.withOpacity(0.5),
                              ),
                            ),
                        errorWidget:
                            (_, __, ___) => Container(
                              color: Colors.white,
                              child: Icon(
                                Icons.store_rounded,
                                size: 50,
                                color: AppColors.primary.withOpacity(0.5),
                              ),
                            ),
                        fit: BoxFit.cover,
                        width: 104,
                        height: 104,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Shop Name
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                shop.shopName ?? "My Shop",
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                  shadows: [
                    Shadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            const SizedBox(height: 8),

            // Owner Name
            Text(
              "Managed by ${user.fullName ?? 'Shop Owner'}",
              style: TextStyle(
                fontSize: 15,
                color: Colors.white.withOpacity(0.95),
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 16),

            // Verification Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color:
                    shop.shopVerified
                        ? const Color(0xFF10B981)
                        : const Color(0xFFFF9800),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: (shop.shopVerified
                            ? const Color(0xFF10B981)
                            : const Color(0xFFFF9800))
                        .withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    shop.shopVerified
                        ? Icons.verified_rounded
                        : Icons.schedule_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    shop.shopVerified
                        ? "Verified Business"
                        : "Pending Verification",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Status Cards (Open/Closed, Categories, Shop ID)
  Widget _buildStatusCards(ShopGlobal shop) {
    return Row(
      children: [
        Expanded(
          child: _buildStatusCard(
            icon: shop.isOpen ? Icons.lock_open_rounded : Icons.lock_rounded,
            label: "Status",
            value: shop.isOpen ? "Open" : "Closed",
            color:
                shop.isOpen ? const Color(0xFF10B981) : const Color(0xFFEF4444),
            bgColor:
                shop.isOpen ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatusCard(
            icon: Icons.category_rounded,
            label: "Categories",
            value: "${shop.shopCategories?.length ?? 0}",
            color: const Color(0xFF8B5CF6),
            bgColor: const Color(0xFFEDE9FE),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Shop Details Card
  Widget _buildShopDetailsCard(ShopGlobal shop) {
    final categoryNames = (shop.shopCategories ?? const <Map<String, dynamic>>[])
        .map((category) => category['categoryName']?.toString().trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildDetailRow(
            icon: Icons.qr_code_2_rounded,
            label: "Shop ID",
            value: shop.shopId.length > 20
                ? "${shop.shopId.substring(0, 20)}..."
                : shop.shopId,
            iconColor: const Color(0xFF3B82F6),
            iconBgColor: const Color(0xFFDBEAFE),
          ),
          if (categoryNames.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildDetailRow(
              icon: Icons.category_outlined,
              label: "Categories",
              value: categoryNames.join(', '),
              iconColor: const Color(0xFF8B5CF6),
              iconBgColor: const Color(0xFFEDE9FE),
            ),
          ],
          if (shop.subCategory != null && shop.subCategory!.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildDetailRow(
              icon: Icons.label_outline,
              label: "Sub Category",
              value: shop.subCategory!,
              iconColor: const Color(0xFFF59E0B),
              iconBgColor: const Color(0xFFFEF3C7),
            ),
          ],
          if (shop.description != null && shop.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildDetailRow(
              icon: Icons.notes_rounded,
              label: "Description",
              value: shop.description!,
              iconColor: const Color(0xFF0F766E),
              iconBgColor: const Color(0xFFCCFBF1),
            ),
          ],
        ],
      ),
    );
  }

  // Contact Section
  Widget _buildContactSection(ShopGlobal shop) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildContactItem(
            icon: Icons.phone_rounded,
            label: "Phone Number",
            value: shop.shopPhone ?? "Not provided",
            iconColor: const Color(0xFF10B981),
            iconBgColor: const Color(0xFFD1FAE5),
            // onTap: shop.shopPhone != null ? () {} : null,
          ),
          Divider(height: 1, thickness: 1, color: Colors.grey.shade100),
          _buildContactItem(
            icon: Icons.email_rounded,
            label: "Email Address",
            value: shop.email ?? "Not provided",
            iconColor: const Color(0xFF3B82F6),
            iconBgColor: const Color(0xFFDBEAFE),
            // onTap: shop.email != null ? () {} : null,
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    required Color iconBgColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Colors.grey.shade400,
              ),
          ],
        ),
      ),
    );
  }

  // Address Card
  Widget _buildAddressCard(ShopGlobal shop) {
    final address = shop.address!;
    final addressLines = <String>[];

    if (address['shopNo']?.toString().isNotEmpty == true) {
      addressLines.add(address['shopNo'].toString());
    }
    if (address['street']?.toString().isNotEmpty == true) {
      addressLines.add(address['street'].toString());
    }

    final cityStateLine = [
      address['area']?.toString() ?? '',
      address['city']?.toString() ?? '',
      address['state']?.toString() ?? '',
    ].where((s) => s.isNotEmpty).join(', ');

    if (cityStateLine.isNotEmpty) {
      addressLines.add(cityStateLine);
    }

    if (address['pincode']?.toString().isNotEmpty == true) {
      addressLines.add("PIN: ${address['pincode']}");
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: Color(0xFFEF4444),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Shop Address",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  addressLines.join('\n'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Gallery Section (view-only; editing is centralized under Edit Profile).
  Widget _buildGallerySection(ShopGlobal shop) {
    final images = shop.shopImages ?? const <String>[];
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (ctx, index) => _buildGalleryImageCard(
          images[index],
          index,
        ),
      ),
    );
  }

  Widget _buildGalleryImageCard(String imageUrl, int index) {
    return Hero(
      tag: 'shop_image_$index',
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              color: Colors.grey.shade200,
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            errorWidget: (_, __, ___) => Container(
              color: Colors.grey.shade200,
              child: Icon(
                Icons.image_not_supported_rounded,
                color: Colors.grey.shade400,
                size: 40,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Section Header
  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // Detail Row Helper
  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    required Color iconBgColor,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
