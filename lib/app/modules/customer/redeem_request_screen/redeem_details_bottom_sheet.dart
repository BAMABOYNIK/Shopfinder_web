import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/utils/navigation_helper.dart';
import '../../../data/models/redeem_request_model.dart';
import '../../../utils/app_constants.dart';
import '../../../utils/app_helpers.dart';

class RedeemDetailsBottomSheet extends StatelessWidget {
  final RedeemRequestModel item;

  const RedeemDetailsBottomSheet({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Redeem Request Details",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    Navigator.of(
                      Get.overlayContext!,
                      rootNavigator: true,
                    ).pop();
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow("Redeem ID", item.redeemId),
                  _buildInfoRow(
                    "Amount",
                    "₹${item.amount}",
                    statusColor: Colors.red,
                  ),
                  _buildInfoRow(
                    "Requested Date",
                    item.requestedAt.toString().substring(0, 16),
                  ),
                  _buildInfoRow(
                    "Status",
                    item.status.replaceAll('_', ' ').toUpperCase(),
                    statusColor: getStatusColor(item.status),
                  ),

                  if (item.utr?.isNotEmpty == true)
                    _buildInfoRow("UTR", item.utr!),

                  if (item.processedAt != null)
                    _buildInfoRow(
                      "Processed Date",
                      item.processedAt!.toString().substring(0, 16),
                    ),

                  const Divider(height: 30),

                  const Text(
                    "Payment Details",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),

                  _buildInfoRow("Payment Method", item.paymentMethod),
                  _buildInfoRow("UPI ID", item.upiId ?? "N/A"),
                  _buildInfoRow("Account Number", item.accountNumber ?? "N/A"),
                  _buildInfoRow("IFSC Code", item.ifscCode ?? "N/A"),
                  _buildInfoRow(
                    "Account Holder",
                    item.accountHolderName ?? "N/A",
                  ),
                  _buildInfoRow("Branch", item.branchName ?? "N/A"),

                  const Divider(height: 30),

                  const Text(
                    "Support Remarks",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item.remarks?.isNotEmpty == true
                          ? item.remarks!
                          : "No remarks from support team",
                      style: const TextStyle(fontSize: 14, height: 1.5),
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? statusColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                    statusColor != null ? FontWeight.w600 : FontWeight.normal,
                color: statusColor ?? Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
