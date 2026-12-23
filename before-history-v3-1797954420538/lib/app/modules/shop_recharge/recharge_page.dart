import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../utils/app_colors.dart';

class PackageSelectionPage extends StatelessWidget {
  static const String _websiteAddress = 'seller.monomart.in';
  final String shopId;

  const PackageSelectionPage({super.key, required this.shopId});

 /* Future<void> _openRechargePortal() async {
    try {
      final opened = await launchUrl(
        Uri.parse(_websiteAddress),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
      if (!opened) {
        Get.snackbar('Unable to open website',
            'Please try again or open seller.monomart.in in your browser.');
      }
    } catch (_) {
      Get.snackbar('Unable to open website',
          'Please try again or open seller.monomart.in in your browser.');
    }
  }*/

  Future<void> _openRechargePortal() async {
    try {
      final Uri url = Uri.parse('https://seller.monomart.in');

      final bool opened = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );

      if (!opened) {
        Get.snackbar(
          'Unable to open website',
          'Please open https://seller.monomart.in in your browser.',
        );
      }
    } catch (e) {
      Get.snackbar(
        'Unable to open website',
        'Please open https://seller.monomart.in in your browser.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(140),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.teal,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back Button & Title Section
                /*  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 16, 8),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          onPressed: () => Get.back(),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Text(
                                'Shop Packages',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              Text(
                                'Manage your subscriptions & plans',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),*/
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 16, 8),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          onPressed: () => Get.back(),
                        ),

                        Expanded(
                          child: Transform.translate(
                            offset: const Offset(-12, 0), // 👈 move slightly left
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Text(
                                  'Shop Packages',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Text(
                                  'Manage your subscriptions & plans',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Custom Animated Tab Bar
                  Container(
                    margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TabBar(
                      indicator: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: AppColors.mainGradient,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      dividerHeight: 0,
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.grey.shade700,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        letterSpacing: 0.3,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      tabs: const [
                        Tab(
                          icon: Icon(Icons.star_rounded, size: 18),
                          text: 'Active Plan',
                        ),
                        Tab(
                          icon: Icon(Icons.flash_on_rounded, size: 18),
                          text: 'Recharge Plans',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: AppColors.appBackgroundGradient,
          ),
          child: TabBarView(
            physics: const BouncingScrollPhysics(),
            children: [
              _buildCurrentAndHistoryTab(),
              _buildWebsiteInformation(context),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== CURRENT & HISTORY TAB ====================

  Widget _buildCurrentAndHistoryTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Active Plan Section with Floating Card Effect
          _buildSectionHeader(
            icon: Icons.star_rounded,
            title: 'Active Subscription',
            subtitle: 'Your current package details',
            color: AppColors.primary,
          ),
          const SizedBox(height: 12),
          StreamBuilder<DocumentSnapshot>(
            stream:
            FirebaseFirestore.instance
                .collection('shops')
                .doc(shopId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildShimmerCard();
              }

              if (!snapshot.hasData || !snapshot.data!.exists) {
                return _buildEmptyCard(
                  icon: Icons.info_outline_rounded,
                  text: 'No active package found',
                  subtitle: 'Please recharge to activate a plan',
                );
              }

              final data = snapshot.data!.data() as Map<String, dynamic>;
              final activePackageId = (data['activePackageId'] ?? '').toString().trim();
              final packageName =
                  data['activePackageId'] ?? 'No Active Package';
              final packageStatus = data['packageStatus'] ?? 'inactive';
              final isActive =
                  packageStatus.toString().toLowerCase() == 'active';

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                transform: Matrix4.translationValues(0, -5, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors:
                      isActive
                          ? [Colors.white, AppColors.lightPrimary]
                          : [Colors.white, Colors.grey.shade50],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: (isActive ? AppColors.primary : Colors.grey)
                            .withOpacity(0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    border: Border.all(
                      color:
                      isActive
                          ? AppColors.primary.withOpacity(0.3)
                          : Colors.grey.shade200,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status Badge & Expiry
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient:
                              isActive
                                  ? LinearGradient(
                                colors: [
                                  AppColors.success,
                                  AppColors.success.withOpacity(0.7),
                                ],
                              )
                                  : LinearGradient(
                                colors: [
                                  Colors.red,
                                  Colors.red.withOpacity(0.7),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isActive
                                      ? Icons.check_circle
                                      : Icons.warning_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isActive ? 'ACTIVE' : 'INACTIVE',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (data['packageExpiryDate'] != null && isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orange.shade200,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.timer_outlined,
                                    size: 14,
                                    color: Colors.orange.shade700,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Expires: ${DateFormat('dd MMM yyyy').format((data['packageExpiryDate'] as Timestamp).toDate())}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.orange.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Package Name with Icon
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              gradient: AppColors.mainGradient,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.star,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              packageName.toString().toUpperCase(),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Package Details Grid
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        childAspectRatio: 2.2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        children: [
                          _buildInfoChip(
                            icon: Icons.calendar_today_rounded,
                            label: 'Start Date',
                            value:
                            data['packageStartDate'] != null
                                ? DateFormat('dd MMM yyyy').format(
                              (data['packageStartDate'] as Timestamp)
                                  .toDate(),
                            )
                                : 'N/A',
                          ),
                          _buildInfoChip(
                            icon: Icons.price_change_rounded,
                            label: 'Price',
                            value: '₹${data['price'] ?? 0}',
                          ),
                          _buildInfoChip(
                            icon: Icons.schedule_rounded,
                            label: 'Duration',
                            value: '${data['durationDays'] ?? 0} Days',
                          ),
                          _buildInfoChip(
                            icon: Icons.category_rounded,
                            label: 'Categories',
                            value:
                            '${(data['categoryLimits'] as Map<String, dynamic>?)?.length ?? 0}',
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Product video allowance from the active package.
                      if (activePackageId.isNotEmpty && !activePackageId.contains('/'))
                      FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        future: FirebaseFirestore.instance
                            .collection('packages')
                            .doc(activePackageId)
                            .get(),
                        builder: (context, packageSnapshot) {
                          final storedLimit = (data['videoLimit'] as num?)?.toInt() ?? 0;
                          final packageLimit =
                              (packageSnapshot.data?.data()?['videoLimit'] as num?)?.toInt() ?? 0;
                          final effectiveLimit = storedLimit > 0 ? storedLimit : packageLimit;
                          return _buildInfoChip(
                            icon: Icons.ondemand_video_rounded,
                            label: 'Product videos (20 sec each)',
                            value: '${data['videoUsed'] ?? 0} / $effectiveLimit slots used',
                          );
                        },
                      )
                      else
                        _buildInfoChip(
                          icon: Icons.ondemand_video_rounded,
                          label: 'Product videos (20 sec each)',
                          value: 'No active package',
                        ),
                      const SizedBox(height: 16),

                      // Category Limits
                      if (data['categoryLimits'] != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(height: 24),
                            Row(
                              children: [
                                Icon(
                                  Icons.category_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Category Limits',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...(data['categoryLimits'] as Map<String, dynamic>)
                                .entries
                                .map(
                                  (e) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          e.key,
                                          style: const TextStyle(
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        e.value.toString(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 32),

          // History Section with Gradient Header
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary.withOpacity(0.1),
                  AppColors.lightPrimary.withOpacity(0.3),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildSectionHeader(
                    icon: Icons.history_rounded,
                    title: 'Recharge History',
                    subtitle: 'Your previous transactions',
                    color: AppColors.secondary,
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<QuerySnapshot>(
                    stream:
                    FirebaseFirestore.instance
                        .collection('recharges')
                        .where('shopId', isEqualTo: shopId)
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShimmerHistoryList();
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return _buildEmptyCard(
                          icon: Icons.history_rounded,
                          text: 'No recharge history',
                          subtitle: 'Your past recharges will appear here',
                        );
                      }

                      final docs = snapshot.data!.docs;

                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: docs.length > 10 ? 10 : docs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item =
                          docs[index].data() as Map<String, dynamic>;
                          final packageName =
                              item['packageName'] ??
                                  item['packageId'] ??
                                  'Package';
                          final amount = item['amount'] ?? 0;
                          final createdAt = item['createdAt'];
                          final paymentStatus =
                              item['paymentStatus']?.toString().toLowerCase() ?? '';
                          final rechargeStatus =
                              item['status']?.toString().toLowerCase() ?? 'pending';
                          final hasActivationStatus =
                          item.containsKey('activationStatus');
                          final activationStatus =
                              item['activationStatus']?.toString().toLowerCase() ?? '';
                          final rechargeSuccessful =
                              rechargeStatus == 'success' || paymentStatus == 'captured';
                          final rechargeFailed = rechargeStatus == 'failed' ||
                              paymentStatus == 'amount_mismatch' ||
                              paymentStatus == 'not_started';
                          final packageActivated = activationStatus == 'activated';
                          final activationFailed = activationStatus == 'failed' ||
                              activationStatus == 'blocked';

                          String date = 'N/A';
                          if (createdAt != null && createdAt is Timestamp) {
                            date = DateFormat(
                              'dd MMM yyyy, hh:mm a',
                            ).format(createdAt.toDate());
                          }

                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: AppColors.mainGradient,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.receipt_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          packageName.toString(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          date,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 5,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: rechargeSuccessful
                                                    ? Colors.green.shade50
                                                    : rechargeFailed
                                                    ? Colors.red.shade50
                                                    : Colors.orange.shade50,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                rechargeSuccessful
                                                    ? 'Recharge Successful'
                                                    : rechargeFailed
                                                    ? 'Recharge Failed'
                                                    : 'Recharge Pending',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w700,
                                                  color: rechargeSuccessful
                                                      ? Colors.green.shade700
                                                      : rechargeFailed
                                                      ? Colors.red.shade700
                                                      : Colors.orange.shade800,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: packageActivated
                                                    ? Colors.green.shade50
                                                    : activationFailed
                                                    ? Colors.red.shade50
                                                    : Colors.grey.shade100,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                packageActivated
                                                    ? 'Package Activated'
                                                    : activationFailed
                                                    ? 'Activation Delayed'
                                                    : !hasActivationStatus && rechargeSuccessful
                                                    ? 'Activation Status N/A'
                                                    : 'Package Not Activated',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w700,
                                                  color: packageActivated
                                                      ? Colors.green.shade700
                                                      : activationFailed
                                                      ? Colors.red.shade700
                                                      : Colors.grey.shade700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppColors.success,
                                          AppColors.success.withOpacity(0.7),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '₹$amount',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== WEBSITE INFORMATION TAB ====================

  Widget _buildWebsiteInformation(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.primary.withOpacity(0.15)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 48,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'Account Services',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Account services are available on our website. '
              'Tap the link below to open the recharge portal:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _openRechargePortal,
              child: const Text(
                _websiteAddress,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            const SizedBox(height: 15),
            ElevatedButton.icon(
              onPressed: () async {
                await Clipboard.setData(const ClipboardData(text: _websiteAddress));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Website address copied!')));
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy website address'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tap the link to open it in your browser.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
    Color? color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: AppColors.mainGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSketchLimitRow({
    required String label,
    required dynamic value,
    double leftPadding = 0,
    bool boldLabel = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(leftPadding, 5, 0, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: boldLabel ? FontWeight.w700 : FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value == null ? "-" : value.toString(),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _toStringMap(dynamic value) {
    if (value is! Map) return <String, dynamic>{};

    return value.map(
          (key, value) => MapEntry(key.toString(), value),
    );
  }

  dynamic _readLimit(
      Map<String, dynamic> values,
      List<String> aliases,
      ) {
    final wanted = aliases.map(_normalizeKey).toSet();

    for (final entry in values.entries) {
      if (wanted.contains(_normalizeKey(entry.key))) {
        return entry.value;
      }
    }
    return null;
  }

  Map<String, dynamic> _extractCategoryLikeLimits(
      Map<String, dynamic> limitations,
      ) {
    const reserved = <String>{
      "allproducts",
      "allproduct",
      "products",
      "productlimit",
      "notifications",
      "notification",
      "notificationlimit",
      "notificationslimit",
      "insights",
      "insight",
      "insightlimit",
      "insightslimit",
      "collectionlevels",
      "collectionlevel",
      "collectionlimit",
      "collectionlevelslimit",
      "categories",
      "categorylimits",
    };

    final result = <String, dynamic>{};

    for (final entry in limitations.entries) {
      final normalized = _normalizeKey(entry.key);

      if (!reserved.contains(normalized) && entry.value is! Map) {
        result[entry.key] = entry.value;
      }
    }

    return result;
  }

  String _normalizeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r"[^a-z0-9]"), "");
  }

  dynamic _firstDataValue(
      Map<String, dynamic> data,
      List<String> aliases,
      ) {
    final wanted = aliases.map(_normalizeKey).toSet();

    for (final entry in data.entries) {
      if (wanted.contains(_normalizeKey(entry.key))) {
        return entry.value;
      }
    }
    return null;
  }

  bool _shouldShowOriginal(dynamic original, dynamic current) {
    if (original == null) return false;

    final originalText = original.toString().trim();
    final currentText = current?.toString().trim() ?? "";

    return originalText.isNotEmpty &&
        originalText != "0" &&
        originalText != currentText;
  }

  String _prettyKey(String key) {
    final normalized = _normalizeKey(key);

    // The sketch label is "New In Area". Also accept the old
    // "hereInArea" spelling so existing Firestore data still renders right.
    if (normalized == "newinarea" || normalized == "hereinarea") {
      return "New In Area";
    }

    final spaced = key
        .replaceAllMapped(
      RegExp(r"([a-z0-9])([A-Z])"),
          (match) => "${match.group(1)} ${match.group(2)}",
    )
        .replaceAll("_", " ")
        .replaceAll("-", " ")
        .trim();

    if (spaced.isEmpty) return key;

    return spaced
        .split(RegExp(r"\s+"))
        .map(
          (part) =>
      part.isEmpty
          ? part
          : "${part[0].toUpperCase()}${part.substring(1)}",
    )
        .join(" ");
  }

  // ==================== SHIMMER LOADING EFFECTS ====================

  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: double.infinity,
        height: 320,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    );
  }

  Widget _buildShimmerHistoryList() {
    return Column(
      children: List.generate(
        3,
            (index) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: 85,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCard({
    required IconData icon,
    required String text,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 16),
          Text(
            text,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
