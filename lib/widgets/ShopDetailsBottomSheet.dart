import 'package:shopfinder/app/widgets/stable_network_image.dart';
// Reusable Shop Details Bottom Sheet

import 'package:flutter/material.dart';

import '../app/data/models/shop_model.dart';
import '../app/utils/app_colors.dart';

class ShopDetailsBottomSheet {
  static void show(BuildContext context, ShopModel shop) {
    final size = MediaQuery.of(context).size;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ShopDetailsContent(shop: shop, size: size),
    );
  }
}

class _ShopDetailsContent extends StatelessWidget {
  final ShopModel shop;
  final Size size;

  const _ShopDetailsContent({required this.shop, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size.height * 0.85,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag Handle
          Container(
            margin: EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Shop Header Card
                  _buildShopHeaderCard(context),

                  SizedBox(height: 20),

                  // Shop Status Section
                  _buildStatusSection(context),

                  SizedBox(height: 20),

                  // Contact Information
                  _buildContactSection(context),

                  SizedBox(height: 20),

                  // Location Information
                  _buildLocationSection(context),

                  SizedBox(height: 20),

                  // Business Hours
                  _buildBusinessHoursSection(context),

                  SizedBox(height: 20),

                  // Additional Info
                  _buildAdditionalInfoSection(context),

                  SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShopHeaderCard(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            // Top Section with Logo and Basic Info
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.lightPrimary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  // Shop Logo
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.2),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 33,
                      backgroundImage:
                          shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                              ? NetworkImage(shop.shopLogo!)
                              : null,
                      backgroundColor: Colors.grey.shade100,
                      child:
                          shop.shopLogo == null || shop.shopLogo!.isEmpty
                              ? Icon(
                                Icons.store,
                                size: 35,
                                color: Colors.grey.shade400,
                              )
                              : null,
                    ),
                  ),

                  SizedBox(width: 16),

                  // Shop Name and Category
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                shop.shopName ?? 'Shop Name',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 8),
                            // Verified Badge
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    shop.shopVerified == true
                                        ? Colors.green
                                        : Colors.orange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    shop.shopVerified == true
                                        ? Icons.verified
                                        : Icons.info_outline,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    shop.shopVerified == true
                                        ? 'Verified'
                                        : 'Unverified',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 6),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            shop.subCategory ?? 'Category',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Banner Image Section
            ClipRRect(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
              child:
                  shop.shopLogo != null && shop.shopLogo!.isNotEmpty
                      ? CachedNetworkImage(
                        imageUrl: shop.shopLogo.toString(),
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder:
                            (_, __) => Container(
                              height: 180,
                              color: Colors.grey.shade100,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                        errorWidget:
                            (_, __, ___) => Container(
                              height: 180,
                              color: Colors.grey.shade100,
                              child: Center(
                                child: Icon(
                                  Icons.store_outlined,
                                  size: 60,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                            ),
                      )
                      : Container(
                        height: 180,
                        color: Colors.grey.shade100,
                        child: Center(
                          child: Icon(
                            Icons.store_outlined,
                            size: 60,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSection(BuildContext context) {
    return _buildSection(
      title: 'Current Status',
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color:
                    shop.shopVerified == true
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                shop.shopVerified == true
                    ? Icons.store
                    : Icons.store_mall_directory_outlined,
                color: shop.shopVerified == true ? Colors.green : Colors.red,
                size: 24,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shop.shopVerified == true
                        ? 'Shop is Open'
                        : 'Shop is Closed',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    shop.shopVerified == true
                        ? 'Currently accepting orders'
                        : 'Will open soon',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactSection(BuildContext context) {
    return _buildSection(
      title: 'Contact Information',
      child: Column(
        children: [
          _buildInfoTile(
            icon: Icons.phone_rounded,
            iconColor: Colors.blue,
            title: 'Phone',
            value: shop.shopPhone ?? 'Not added',
            onTap:
                shop.shopPhone != null
                    ? () {
                      // Add phone call functionality
                    }
                    : null,
          ),
          SizedBox(height: 12),
          _buildInfoTile(
            icon: Icons.email_rounded,
            iconColor: Colors.orange,
            title: 'Email',
            value: shop.email ?? 'Not added',
            onTap:
                shop.email != null
                    ? () {
                      // Add email functionality
                    }
                    : null,
          ),
        ],
      ),
    );
  }

  Widget _buildLocationSection(BuildContext context) {
    return _buildSection(
      title: 'Location',
      child: _buildInfoTile(
        icon: Icons.location_on_rounded,
        iconColor: Colors.red,
        title: 'Address',
        value: shop.address!["city"] ?? 'Not added',
        subtitle:
            '${shop.address!["city"] ?? ''}, ${shop.address!["pincode"] ?? ''}',
        onTap: () {
          // Add map navigation functionality
        },
      ),
    );
  }

  Widget _buildBusinessHoursSection(BuildContext context) {
    return _buildSection(
      title: 'Business Hours',
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            _buildHourRow('Monday - Friday', '9:00 AM - 8:00 PM'),
            Divider(height: 20),
            _buildHourRow('Saturday', '10:00 AM - 6:00 PM'),
            Divider(height: 20),
            _buildHourRow('Sunday', 'Closed'),
          ],
        ),
      ),
    );
  }

  Widget _buildAdditionalInfoSection(BuildContext context) {
    return _buildSection(
      title: 'Additional Information',
      child: Column(
        children: [
          _buildInfoRow('Shop ID', shop.shopId ?? 'N/A'),
          SizedBox(height: 12),
          _buildInfoRow('Category', shop.subCategory ?? 'N/A'),
          SizedBox(height: 12),
          _buildInfoRow('Sub Category', shop.subCategory ?? 'N/A'),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 12),
        child,
      ],
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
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

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildHourRow(String day, String hours) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          day,
          style: TextStyle(
            fontSize: 13,
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          hours,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
