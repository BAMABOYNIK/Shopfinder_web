import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/modules/auth/user_profile_screen/user_profile_controller.dart';

import '../../../data/models/user_model.dart';
import '../../../utils/app_colors.dart';

class UserProfileScreen extends GetView<UserProfileController> {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<UserProfileController>(
      builder: (ctrl) {
        final user = ctrl.user.value;

        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: Colors.white,
          body: CustomScrollView(
            slivers: [
              // ── Header (reactive via GetBuilder) ──────────────────────────────
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                backgroundColor: AppColors.primary.withOpacity(0.9),
                flexibleSpace: FlexibleSpaceBar(
                  background: _buildHeaderSection(user),
                ),
                leading: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                ),
                title: const Text(
                  "User Profile Details",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ),

              // ── Main Content ─────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),

                    // Quick Actions
                    _buildQuickActions(ctrl),

                    const SizedBox(height: 24),

                    // Personal Details
                    _buildExpandableSection(
                      title: "Personal Details",
                      icon: Icons.person_outline_rounded,
                      child: _buildPersonalDetails(user),
                    ),

                    const SizedBox(height: 16),

                    // Contact Information
                    _buildExpandableSection(
                      title: "Contact Information",
                      icon: Icons.contacts_rounded,
                      child: _buildContactDetails(user),
                    ),

                    const SizedBox(height: 16),

                    // Address Details (conditional)
                    if (user.address != null && user.address!.isNotEmpty)
                      _buildExpandableSection(
                        title: "Address Details",
                        icon: Icons.location_city_rounded,
                        child: _buildAddressDetails(user),
                      ),

                    const SizedBox(height: 16),

                    // Account & Security
                    _buildExpandableSection(
                      title: "Account & Security",
                      icon: Icons.security_rounded,
                      child: _buildAccountSecurity(user),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Header Section
  // ────────────────────────────────────────────────────────────────
  Widget _buildHeaderSection(UserModel user) {
    return SafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 50),

          Hero(
            tag: 'profile_logo',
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
                radius: 45,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.grey.shade100,
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: user.profileImage ?? '',
                      placeholder: (_, __) => _buildProfilePlaceholder(),
                      errorWidget: (_, __, ___) => _buildProfilePlaceholder(),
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

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              user.fullName ?? "User",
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          Text(
            user.email ?? "email@example.com",
            style: TextStyle(
              fontSize: 15,
              color: Colors.white.withOpacity(0.95),
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color:
                  user.isVerified!
                      ? const Color(0xFF10B981)
                      : const Color(0xFFFF9800),
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: (user.isVerified!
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
                  user.isVerified!
                      ? Icons.verified_rounded
                      : Icons.schedule_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  user.isVerified! ? "Verified" : "Pending",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePlaceholder() {
    return Container(
      color: Colors.white,
      child: Icon(
        Icons.person_rounded,
        size: 40,
        color: AppColors.primary.withOpacity(0.5),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Quick Actions
  // ────────────────────────────────────────────────────────────────
  Widget _buildQuickActions(UserProfileController ctrl) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Quick Actions",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          _buildQuickActionCard(
            icon: Icons.edit_rounded,
            label: "Edit Profile",
            color: const Color(0xFF3B82F6),
            onTap: ctrl.goToEditProfile, // using controller method
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Expandable Section (reusable)
  // ────────────────────────────────────────────────────────────────
  Widget _buildExpandableSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Theme(
        data: ThemeData().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          children: [child],
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Personal Details
  // ────────────────────────────────────────────────────────────────
  Widget _buildPersonalDetails(UserModel user) {
    return Column(
      children: [
        _buildDetailTile(
          label: "Full Name",
          value: user.fullName ?? "Not provided",
          icon: Icons.badge_rounded,
        ),
        _buildDetailTile(
          label: "Username",
          value: user.username ?? "Not set",
          icon: Icons.person_pin_rounded,
        ),
        if (user.dob != null && user.dob!.isNotEmpty)
          _buildDetailTile(
            label: "Date of Birth",
            value: _formatDate(user.dob!),
            icon: Icons.cake_rounded,
          ),
        _buildDetailTile(
          label: "Member Since",
          value: _formatMemberSince(user.createdAt),
          icon: Icons.history_rounded,
          isLast: true,
        ),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Contact Details
  // ────────────────────────────────────────────────────────────────
  Widget _buildContactDetails(UserModel user) {
    return Column(
      children: [
        _buildDetailTile(
          label: "Email",
          value: user.email ?? "Not provided",
          icon: Icons.email_rounded,
          trailing:
              user.email != null
                  ? Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: Colors.grey.shade400,
                  )
                  : null,
        ),
        _buildDetailTile(
          label: "Phone",
          value: user.phone ?? "Not provided",
          icon: Icons.phone_rounded,
          trailing:
              user.phone != null
                  ? Icon(
                    Icons.call_rounded,
                    size: 18,
                    color: Colors.grey.shade400,
                  )
                  : null,
          isLast: true,
        ),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Address Details
  // ────────────────────────────────────────────────────────────────
  Widget _buildAddressDetails(UserModel user) {
    final address = user.address!;
    final addressParts = <Map<String, String>>[];

    if (address['houseNo']?.toString().isNotEmpty == true) {
      addressParts.add({
        "label": "House No",
        "value": address['houseNo'].toString(),
      });
    }
    if (address['area']?.toString().isNotEmpty == true) {
      addressParts.add({"label": "Area", "value": address['area'].toString()});
    }
    if (address['street']?.toString().isNotEmpty == true) {
      addressParts.add({
        "label": "Street",
        "value": address['street'].toString(),
      });
    }
    if (address['city']?.toString().isNotEmpty == true) {
      addressParts.add({"label": "City", "value": address['city'].toString()});
    }
    if (address['pincode']?.toString().isNotEmpty == true) {
      addressParts.add({
        "label": "PIN Code",
        "value": address['pincode'].toString(),
      });
    }

    return Column(
      children:
          addressParts.asMap().entries.map((entry) {
            return _buildDetailTile(
              label: entry.value["label"]!,
              value: entry.value["value"]!,
              icon: Icons.location_on_rounded,
              isLast: entry.key == addressParts.length - 1,
            );
          }).toList(),
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Account & Security
  // ────────────────────────────────────────────────────────────────
  Widget _buildAccountSecurity(UserModel user) {
    return Column(
      children: [
        _buildDetailTile(
          label: "Verification Status",
          value: user.isVerified! ? "Verified ✓" : "Not Verified",
          icon: Icons.verified_user_rounded,
        ),
        _buildDetailTile(
          label: "Account Role",
          value: _getRoleText(user.role),
          icon: Icons.admin_panel_settings_rounded,
        ),
        if (user.shopId != null && user.shopId!.isNotEmpty)
          _buildDetailTile(
            label: "Linked Shop ID",
            value:
                user.shopId!.length > 25
                    ? "${user.shopId!.substring(0, 25)}..."
                    : user.shopId!,
            icon: Icons.store_mall_directory_rounded,
            isLast: true,
          ),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Detail Tile
  // ────────────────────────────────────────────────────────────────
  Widget _buildDetailTile({
    required String label,
    required String value,
    required IconData icon,
    Widget? trailing,
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: Colors.grey.shade600),
              const SizedBox(width: 12),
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
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing],
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, color: Colors.grey.shade200),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────────
  // Helper Methods
  // ────────────────────────────────────────────────────────────────
  String _getRoleText(String? role) {
    if (role == null) return "Customer";
    switch (role.toLowerCase()) {
      case 'both':
        return "Customer & Shopkeeper";
      case 'shopkeeper':
        return "Shopkeeper";
      default:
        return "Customer";
    }
  }

  String _formatMemberSince(dynamic createdAt) {
    if (createdAt == null) return "Unknown";

    DateTime date;
    if (createdAt is Timestamp) {
      date = createdAt.toDate();
    } else if (createdAt is int) {
      date = DateTime.fromMillisecondsSinceEpoch(createdAt);
    } else {
      return "Invalid date";
    }

    return "${_getMonthName(date.month)} ${date.year}";
  }

  String _getMonthName(int month) {
    const months = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December",
    ];
    return months[month - 1];
  }

  String _formatDate(String date) {
    return date; // Improve with intl package if needed
  }
}
