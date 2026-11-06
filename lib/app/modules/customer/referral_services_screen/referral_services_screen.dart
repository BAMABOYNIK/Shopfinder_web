import 'package:shopfinder/app/config/app_branding.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shopfinder/app/modules/customer/referral_services_screen/referral_network_page.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../data/models/CombinedHistoryItem.dart';
import '../../../data/models/redeem_request_model.dart';
import '../../../data/models/referal_model.dart';
import '../../../utils/app_constants.dart';
import '../../../utils/app_helpers.dart';
import '../redeem_request_screen/redeem_details_bottom_sheet.dart';
import '../redeem_request_screen/redeem_request_screen.dart';
import '../wallet_debit/wallet_withdraw_sheet.dart';
import 'referral_services_controller.dart';

/*class ReferralServicesScreen extends StatelessWidget {
  const ReferralServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReferralServicesController>();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Referral Services',
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Tab Bar
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Obx(
                () => Row(
                  children: [
                    _buildTab("Referral Earnings ", 0, controller),
                    const SizedBox(width: 12),
                    _buildTab("Referrals", 1, controller),
                  ],
                ),
              ),
            ),

            // Tab Content
            Expanded(
              child: Obx(
                () =>
                    controller.currentTab.value == 0
                        ? _buildHistoryTab(controller)
                        : _buildOverviewTab(controller),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(
    String title,
    int index,
    ReferralServicesController controller,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.currentTab.value = index,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color:
                controller.currentTab.value == index
                    ? AppColors.primary
                    : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color:
                  controller.currentTab.value == index
                      ? Colors.white
                      : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  // ==================== OVERVIEW TAB ====================
  Widget _buildOverviewTab(ReferralServicesController controller) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Text(
            "Invite Friends & Earn Rewards",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            "Share ${AppBranding.name} and earn real money in your wallet!",
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Wallet Balance Card (New & Important)
          Obx(
            () => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  const Text(
                    "Wallet Balance",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  Text(
                    "₹${controller.walletBalance.value.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
 /// ---------------------Redeem Button-------------------------------------
                    child: ElevatedButton(
                     // onPressed: () => _showRedeemDialog(controller),
                      onPressed: () => WalletWithdrawSheet.show(),
                     /* onPressed: () {
                        Get.bottomSheet(
                          const RedeemRequestPage(),
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          enableDrag: true,
                          isDismissible: true,
                          ignoreSafeArea: false,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(24),
                            ),
                          ),
                        ).then((value) {
                          print("Bottom sheet closed");
                        });
                      },*/
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        "Request Redeem",
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Earnings Cards (Total Earned + Total Referrals)
          Row(
            children: [
              _buildEarningsCard(
                "Total Earned",
                "₹${controller.totalEarnings.value.toStringAsFixed(2)}",
                "From Referrals",
                Icons.account_balance_wallet,
              ),
              const SizedBox(width: 12),
              _buildEarningsCard(
                "Total Referrals",
                "${controller.totalReferrals.value}",
                "People Joined",
                Icons.people,
              ),
            ],
          ),

          Center(
            child: Lottie.asset(
              'assets/lottie/Refer and Earn.json',
              height: 150,
              fit: BoxFit.contain,
            ),
          ),



          const SizedBox(height: 28),


          const SizedBox(height: 10),

          _buildNetworkButton(controller),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildNetworkButton(ReferralServicesController controller) {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: () => Get.to(() => const ViewAllReferralNetworkPage()),
        icon: const Icon(Icons.people_outline_rounded, size: 24),
        label: const Text(
          "View Full Referral Network",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        style: TextButton.styleFrom(
          foregroundColor: Colors.blue.shade700,
          // Default text & icon color
          backgroundColor: Colors.blue.shade50,
          // Light blue background
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          // Pressed / Hover effect
          overlayColor: Colors.blue.shade100,
          // Blue ripple on tap
          elevation: 0,
        ),
      ),
    );
  }

  // Redeem Dialog
  void _showRedeemDialog(ReferralServicesController controller) {
    final amountController = TextEditingController();

    Get.dialog(
      AlertDialog(
        title: const Text("Request Wallet Redemption"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Obx(
              () => Text(
                "Available Balance: ₹${controller.walletBalance.value.toStringAsFixed(2)}",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Amount to Redeem (₹)",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              final amount = double.tryParse(amountController.text) ?? 0;
              if (amount > 0) {
                controller.requestRedeem(amount);
                Get.back();
              } else {
                Get.snackbar("Error", "Please enter valid amount");
              }
            },
            child: const Text("Submit Request"),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBox({
    required String title,
    required String description,
    required Color color,
    required IconData icon,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 8,
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== HISTORY TAB ====================
  Widget _buildHistoryTab(ReferralServicesController controller) {
    // Text editing controller for search
    final TextEditingController searchController = TextEditingController();

    return Column(
      children: [
        // Search Bar
        // Padding(
        //   padding: const EdgeInsets.all(16),
        //   child: Container(
        //     decoration: BoxDecoration(
        //       color: Colors.white,
        //       borderRadius: BorderRadius.circular(12),
        //       boxShadow: [
        //         BoxShadow(
        //           color: Colors.grey.withOpacity(0.1),
        //           spreadRadius: 1,
        //           blurRadius: 4,
        //           offset: const Offset(0, 2),
        //         ),
        //       ],
        //     ),
        //     child: TextField(
        //       controller: searchController,
        //
        //       onChanged: (value) {
        //         controller.filterReferralHistory(value);
        //         // Reset visible items count when searching
        //         controller.visibleItemsCount.value = 10;
        //       },
        //       decoration: InputDecoration(
        //         hintText: "Search by shop name, referrer name, or type...",
        //         prefixIcon: const Icon(
        //           Icons.search_rounded,
        //           color: Colors.grey,
        //         ),
        //         suffixIcon:
        //             searchController.text.isNotEmpty
        //                 ? IconButton(
        //                   icon: const Icon(Icons.clear_rounded),
        //                   onPressed: () {
        //                     searchController.clear();
        //                     controller.filterReferralHistory('');
        //                     controller.visibleItemsCount.value = 10;
        //                   },
        //                 )
        //                 : Container(),
        //
        //         border: OutlineInputBorder(
        //           borderRadius: BorderRadius.circular(12),
        //           borderSide: BorderSide.none,
        //         ),
        //         filled: true,
        //         fillColor: Colors.grey.shade50,
        //         contentPadding: const EdgeInsets.symmetric(
        //           horizontal: 16,
        //           vertical: 14,
        //         ),
        //       ),
        //     ),
        //   ),
        // ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Referral Code & Link Section
              const Text(
                "Your Referral Code",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
    return  ListView(padding: const EdgeInsets.all(16),
        children: [
          // Header with Total & Redeem
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Total Earned", style: TextStyle(fontSize: 14)),
                    Obx(
                          () => Text(
                        "₹${controller.totalEarnings.value.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
 /// --------------------Redeem Button----------------------------
                ElevatedButton(
                 // onPressed: () => _showRedeemDialog(controller),
                  onPressed: () => WalletWithdrawSheet.show(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: const Text(
                      "Request Redeem",
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Filters & Search (You can enhance later)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: controller.filterReferralHistory,
                    decoration: InputDecoration(
                      hintText: "Search by name...",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.filter_list_rounded),
                ),
              ],
            ),
          ),

          Center(
            child: Lottie.asset(
              'assets/lottie/Refer and Earn.json',
              height: 180,
              fit: BoxFit.contain,
            ),
          ),
          // Referral Code & Link Section (unchanged)
          const Text(
            "Your Referral Code",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    // Code + Barcode
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Obx(
                          () => Text(
                            controller.referralCode?.value ?? '',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 4,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: controller.copyReferralCode,
                          icon: const Icon(Icons.copy_rounded, size: 22),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                    Obx(
                      () => BarcodeWidget(
                        barcode: Barcode.code39(),
                        data: controller.referralCode?.value ?? '',
                        width: 280,
                        height: 80,
                        drawText: false,
                      ),
                    ),

                    const SizedBox(height: 20),
                    const Divider(),

                    // Referral Link
                    Row(
                      children: [
                        const Text(
                          "Referral Link:",
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Obx(
                            () => Text(
                              controller.referralLink?.value ?? '',
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: controller.copyReferralLink,
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Share Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          SharePlus.instance.share(
                            ShareParams(
                              text: '''Hey! 👋

I've been using ${AppBranding.name} to discover nearby shops and it's super useful! 🛒

You should try it too:

👉 ${controller.referralLink?.value ?? ''}

Use my referral code while signing up:
👉 ${controller.referralCode?.value ?? ''}

Thank You! 😄
''',
                            ),
                          );
                        },
                        icon: const Icon(Icons.share_rounded),
                        label: const Text("Share Now"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // How It Works
              const Text(
                "How It Works",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              _buildInfoBox(
                title: "Level 1 - Direct Referral (First Recharge)",
                description:
                    "When your referred user makes their FIRST recharge → You get ₹50 commission",
                color: Colors.green.shade700,
                icon: Icons.person_add_rounded,
                subtitle: "One-time bonus for first recharge only",
              ),
              const SizedBox(height: 12),

              _buildInfoBox(
                title: "Level 1 - Direct Referral (Second Recharge)",
                description:
                    "When your referred user makes their SECOND recharge → You get ₹40 commission",
                color: Colors.green.shade600,
                icon: Icons.repeat_rounded,
                subtitle: "Second recharge reward",
              ),
              const SizedBox(height: 12),

              _buildInfoBox(
                title: "Level 2 - Indirect Referral (First Recharge Only)",
                description:
                    "When your friend's referred user makes their FIRST recharge → You get ₹10 commission",
                color: Colors.orange.shade700,
                icon: Icons.people_outline_rounded,
                subtitle: "Only the first recharge of indirect referral",
              ),
              const SizedBox(height: 10),

              // History List
              const Text(
                "Transactions History",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Transactions List with Pagination
              Obx(() {
                // Use filtered history if searching, otherwise use combined history
                final dataToShow =
                    searchController.text.isNotEmpty
                        ? controller.filteredReferralHistory
                        : controller.combinedHistory;

                if (dataToShow.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text("No transactions found"),
                    ),
                  );
                }

                // Get only the items to show (first visibleItemsCount items)
                final visibleItems =
                    dataToShow
                        .take(controller.visibleItemsCount.value)
                        .toList();

                return Column(
                  children: [
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleItems.length,
                      itemBuilder: (context, index) {
                        final item = visibleItems[index];

                        // Check if it's CombinedHistoryItem or ReferralEarning
                        if (item is CombinedHistoryItem) {
                          if (item.type == HistoryType.earning) {
                            return _buildEarningCard(item.earning!);
                          } else {
                            return _buildRedeemCard(item.redeem!);
                          }
                        } else if (item is ReferralEarning) {
                          // For search results (ReferralEarning objects)
                          return _buildEarningCard(item);
                        }

                        return const SizedBox.shrink();
                      },
                    ),

                    // Load More Button
                    if (controller.visibleItemsCount.value < dataToShow.length)
                      OutlinedButton(
                        onPressed: () {
                          controller.visibleItemsCount.value += 10;
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.expand_more_rounded, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              "Load More (${controller.visibleItemsCount.value}/${dataToShow.length})",
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 10),
                  ],
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEarningCard(ReferralEarning item) {
    final isLevel1 = item.level == 1;
    final statusColor = getStatusColor(item.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 SHOP (trigger source)
                Text(
                  item.fromShopName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),

                const SizedBox(height: 4),

                // 🔹 DATE + LEVEL
                Text(
                  "${item.createdAt.toString().substring(0, 10)} • Level ${item.level}",
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),

                const SizedBox(height: 4),

                // 🔹 TYPE
                Text(
                  item.type,
                  style: TextStyle(
                    fontSize: 12,
                    color: isLevel1 ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                // 🔹 WHO EARNED
                Text(
                  "Earned by: ${item.referrerName}",
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),

                // 🔹 RECHARGE NUMBER
                Text(
                  "Recharge #${item.rechargeNumber}",
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 🔹 AMOUNT
              Text(
                "+ ₹${item.amount}",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),

              const SizedBox(height: 6),

              // 🔹 STATUS
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRedeemCard(RedeemRequestModel item) {
    final statusColor = getStatusColor(item.status);
    final isUPI = item.paymentMethod.toUpperCase().contains("UPI");
    return GestureDetector(
      onTap: () {
        Get.bottomSheet(
          RedeemDetailsBottomSheet(item: item),
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          enableDrag: true,
          isDismissible: true,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        "Redeem Request",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isUPI
                                  ? Colors.purple.shade50
                                  : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(
                          isUPI ? "UPI Transfer" : "Bank Transfer",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isUPI ? Colors.purple : Colors.blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.redeemId,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.requestedAt.toString().substring(0, 10),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "- ₹${item.amount}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'credited':
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      case 'payout_pending':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}*/
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shopfinder/app/modules/customer/referral_services_screen/referral_network_page.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

import '../../../data/models/CombinedHistoryItem.dart';
import '../../../data/models/redeem_request_model.dart';
import '../../../data/models/referal_model.dart';
import '../../../utils/app_helpers.dart';
import '../redeem_request_screen/redeem_details_bottom_sheet.dart';
import '../wallet_debit/wallet_withdraw_sheet.dart';
import 'referral_services_controller.dart';
import 'referral_download_card.dart';

class ReferralServicesScreen extends StatelessWidget {
  const ReferralServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReferralServicesController>();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Referral Services',
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Obx(
                    () => Row(
                  children: [
                    _buildTab("Referral Earnings", 0, controller),
                    const SizedBox(width: 12),
                    _buildTab("Referrals", 1, controller),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Obx(
                    () => controller.currentTab.value == 0
                    ? _buildOverviewTab(controller)
                    : _buildHistoryTab(controller),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String title, int index, ReferralServicesController controller) {
    final selected = controller.currentTab.value == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => controller.currentTab.value = index,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(ReferralServicesController controller) {
    final searchController = TextEditingController();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              "Invite Friends & Earn Rewards",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              "Share ${AppBranding.name} and earn real money in your wallet!",
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          ),
          const SizedBox(height: 20),

          Obx(
                () => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  const Text(
                    "Wallet Balance",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  Text(
                    "₹${controller.walletBalance.value.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => WalletWithdrawSheet.show(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        "Request Redeem",
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          Obx(
                () => Row(
              children: [
                _buildEarningsCard(
                  "Total Earned",
                  "₹${controller.totalEarnings.value.toStringAsFixed(2)}",
                  "From Referrals",
                  Icons.account_balance_wallet,
                ),
                const SizedBox(width: 12),
                _buildEarningsCard(
                  "Total Referrals",
                  "${controller.totalReferrals.value}",
                  "People Joined",
                  Icons.people,
                ),
              ],
            ),
          ),

          Center(
            child: Lottie.asset(
              'assets/lottie/Refer and Earn.json',
              height: 150,
              fit: BoxFit.contain,
            ),
          ),

          const SizedBox(height: 28),
          const Text(
            "Transactions History",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          Obx(() {
            final isSearching = searchController.text.trim().isNotEmpty;
            final dataToShow = isSearching
                ? controller.filteredReferralHistory
                : controller.combinedHistory;

            if (dataToShow.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text("No transactions found"),
                ),
              );
            }

            final visibleItems =
            dataToShow.take(controller.visibleItemsCount.value).toList();

            return Column(
              children: [
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: visibleItems.length,
                  itemBuilder: (context, index) {
                    final item = visibleItems[index];

                    if (item is CombinedHistoryItem) {
                      if (item.type == HistoryType.earning) {
                        return _buildEarningCard(item.earning!);
                      } else {
                        return _buildRedeemCard(item.redeem!);
                      }
                    }

                    if (item is ReferralEarning) {
                      return _buildEarningCard(item);
                    }

                    return const SizedBox.shrink();
                  },
                ),

                if (controller.visibleItemsCount.value < dataToShow.length)
                  OutlinedButton(
                    onPressed: () {
                      controller.visibleItemsCount.value += 10;
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      "Load More (${controller.visibleItemsCount.value}/${dataToShow.length})",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            );
          }),

          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(ReferralServicesController controller) {


    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        /* Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Total Earned", style: TextStyle(fontSize: 14)),
                Obx(
                      () => Text(
                    "₹${controller.totalEarnings.value.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () => WalletWithdrawSheet.show(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
              ),
              child: const Text(
                "Request Redeem",
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        TextField(
          controller: searchController,
          onChanged: (value) {
            controller.filterReferralHistory(value);
            controller.visibleItemsCount.value = 10;
          },
          decoration: InputDecoration(
            hintText: "Search by name...",
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),*/

        Center(
          child: Lottie.asset(
            'assets/lottie/Refer and Earn.json',
            height: 180,
            fit: BoxFit.contain,
          ),
        ),

        const Text(
          "Your Referral Code",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),

        _buildReferralCodeBox(controller),

        const SizedBox(height: 16),

        const Text(
          "How It Works",
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildInfoBox(
          title: "Level 1 - Direct Referral (First Recharge)",
          description:
          "When your referred user makes their FIRST recharge → You get ₹50 commission",
          color: Colors.green.shade700,
          icon: Icons.person_add_rounded,
          subtitle: "One-time bonus for first recharge only",
        ),
        const SizedBox(height: 12),

        _buildInfoBox(
          title: "Level 1 - Direct Referral (Second Recharge)",
          description:
          "When your referred user makes their SECOND recharge → You get ₹40 commission",
          color: Colors.green.shade600,
          icon: Icons.repeat_rounded,
          subtitle: "Second recharge reward",
        ),
        const SizedBox(height: 12),

        _buildInfoBox(
          title: "Level 2 - Indirect Referral (First Recharge Only)",
          description:
          "When your friend's referred user makes their FIRST recharge → You get ₹10 commission",
          color: Colors.orange.shade700,
          icon: Icons.people_outline_rounded,
          subtitle: "Only the first recharge of indirect referral",
        ),

        const SizedBox(height: 18),

        _buildNetworkButton(),
      ],
    );
  }

  Widget _buildReferralCodeBox(ReferralServicesController controller) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Obx(
                    () => Text(
                  controller.referralCode?.value ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                ),
              ),
              IconButton(
                onPressed: controller.copyReferralCode,
                icon: const Icon(Icons.copy_rounded, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Preview and download the entire branded white-bordered card.
          // The QR encodes the registration link, not plain text, so it can
          // be scanned to open the correct signup page.
          Obx(() => ReferralDownloadCard(
            referralCode: controller.referralCode?.value ?? '',
            referralLink: controller.referralLink?.value ?? '',
            hasShop: controller.referralHasShop.value,
            displayName: controller.referralCardName.value,
          )),
          const SizedBox(height: 20),
          const Divider(),
          Row(
            children: [
              const Text(
                "Referral Link:",
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Obx(
                      () => Text(
                    controller.referralLink?.value ?? '',
                    style: TextStyle(
                      color: Colors.blue.shade700,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              IconButton(
                onPressed: controller.copyReferralLink,
                icon: const Icon(Icons.copy_rounded, color: Colors.blue),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(
                    text: '''Hey! 👋

I've been using ${AppBranding.name} to discover nearby shops and it's super useful! 🛒

You should try it too:

👉 ${controller.referralLink?.value ?? ''}

Use my referral code while signing up:
👉 ${controller.referralCode?.value ?? ''}

Thank You! 😄
''',
                  ),
                );
              },
              icon: const Icon(Icons.share_rounded),
              label: const Text("Share Now"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkButton() {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: () => Get.to(() => const ViewAllReferralNetworkPage()),
        icon: const Icon(Icons.people_outline_rounded, size: 24),
        label: const Text(
          "View Full Referral Network",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        style: TextButton.styleFrom(
          foregroundColor: Colors.blue.shade700,
          backgroundColor: Colors.blue.shade50,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          overlayColor: Colors.blue.shade100,
        ),
      ),
    );
  }

  Widget _buildEarningsCard(
      String title,
      String value,
      String subtitle,
      IconData icon,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBox({
    required String title,
    required String description,
    required Color color,
    required IconData icon,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 8,
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningCard(ReferralEarning item) {
    final isLevel1 = item.level == 1;
    final statusColor = getStatusColor(item.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.fromShopName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${item.createdAt.toString().substring(0, 10)} • Level ${item.level}",
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  item.type,
                  style: TextStyle(
                    fontSize: 12,
                    color: isLevel1 ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  "Earned by: ${item.referrerName}",
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  "Recharge #${item.rechargeNumber}",
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "+ ₹${item.amount}",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRedeemCard(RedeemRequestModel item) {
    final statusColor = getStatusColor(item.status);
    final isUPI = item.paymentMethod.toUpperCase().contains("UPI");

    return GestureDetector(
      onTap: () {
        Get.bottomSheet(
          RedeemDetailsBottomSheet(item: item),
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          enableDrag: true,
          isDismissible: true,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        "Redeem Request",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isUPI
                              ? Colors.purple.shade50
                              : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(
                          isUPI ? "UPI Transfer" : "Bank Transfer",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isUPI ? Colors.purple : Colors.blue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.redeemId,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.requestedAt.toString().substring(0, 10),
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "- ₹${item.amount}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
