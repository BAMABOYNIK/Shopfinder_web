import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/widgets/CustomTextField.dart';
import '../../../utils/app_helpers.dart';
import 'redeem_request_controller.dart';

class RedeemRequestPage extends StatelessWidget {
  const RedeemRequestPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(RedeemRequestController());

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ==================== TITLE - Only Show on Amount Screen ====================
            Obx(
              () =>
                  controller.showPaymentSection.value
                      ? const SizedBox() // Hide title on payment screen
                      : Column(
                        children: [
                          const Text(
                            "Request Redemption",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Withdraw money from your referral wallet",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
            ),

            // ==================== MAIN CONTENT ====================
            Obx(
              () =>
                  controller.showPaymentSection.value
                      ? _buildPaymentSection(controller)
                      : _buildAmountSection(controller),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ====================== SCREEN 1: Amount ======================
  // ====================== SCREEN 1: Amount ======================
  Widget _buildAmountSection(RedeemRequestController controller) {
    final _amountFormKey = GlobalKey<FormState>(); // ← Form Key

    return Form(
      key: _amountFormKey,
      child: Column(
        children: [
          // Balance Card
          Obx(
            () => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet, color: Colors.green),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Available Balance",
                        style: TextStyle(fontSize: 13),
                      ),
                      Text(
                        "₹${controller.walletBalance.value.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 15),

          CustomTextField(
            label: "Enter Amount (₹)",
            hint: "Enter amount (100 - 500)",
            controller: controller.amountController,
            icon: Icons.currency_rupee,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return "Please enter amount";
              }

              final amount = double.tryParse(value.trim());
              if (amount == null) {
                return "Please enter a valid number";
              }

              if (amount < 100) {
                return "Minimum amount is ₹100";
              }

              if (amount > 500) {
                return "Maximum amount is ₹500";
              }

              return null;
            },
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.amber, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Note:\n• Minimum ₹100 & Maximum ₹500 per request\n• You can make only 2 redeem requests per month",
                    style: TextStyle(fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          // Next Button with Validation
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                // Validate form before proceeding
                if (_amountFormKey.currentState!.validate()) {
                  controller.showPaymentSection.value = true;
                } else {
                  // Optional: Show snackbar if validation fails
                  AppHelpers.showWarning(
                    message: "Please correct the amount field",
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                "Next - Payment Details",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ====================== SCREEN 2: Payment Method ======================
  Widget _buildPaymentSection(RedeemRequestController controller) {
    final _paymentFormKey = GlobalKey<FormState>(); // Form Key for Payment

    return Form(
      key: _paymentFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back Button + Title
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: () => controller.showPaymentSection.value = false,
              ),
              const Text(
                "Payment Details",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            "Select Payment Method",
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 8),

          Obx(
            () => Row(
              children: [
                _buildMethodChip("UPI", "upi", controller),
                const SizedBox(width: 12),
                _buildMethodChip("Bank Account", "bank", controller),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Conditional Fields with Validation
          Obx(
            () =>
                controller.paymentMethod.value == 'upi'
                    ? CustomTextField(
                      label: "UPI ID",
                      hint: "example@upi",
                      controller: controller.upiIdController,
                      icon: Icons.account_balance,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "UPI ID is required";
                        }
                        if (!value.contains('@')) {
                          return "Enter valid UPI ID (e.g. name@upi)";
                        }
                        return null;
                      },
                    )
                    : Column(
                      children: [
                        CustomTextField(
                          label: "Account Number",
                          hint: "",
                          controller: controller.accountNumberController,
                          icon: Icons.numbers,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return "Account Number is required";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: "IFSC Code",
                          hint: "SBIN0001234",
                          controller: controller.ifscController,
                          icon: Icons.code,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return "IFSC Code is required";
                            }
                            if (value.length < 4) {
                              return "Enter valid IFSC Code";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: "Account Holder Name",
                          hint: "",
                          controller: controller.holderNameController,
                          icon: Icons.person,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return "Account Holder Name is required";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: "Branch Name",
                          hint: "",
                          controller: controller.branchController,
                          icon: Icons.location_on,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return "Branch Name is required";
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
          ),

          const SizedBox(height: 40),

          // Submit Button with Validation
          Obx(
            () => SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed:
                    (controller.isLoading.value || !controller.canRequestRedeem)
                        ? null
                        : () {
                          if (_paymentFormKey.currentState!.validate()) {
                            controller.requestRedeem();
                          } else {
                            AppHelpers.showWarning(
                              message:
                                  "Please fill all required fields correctly",
                            );
                          }
                        },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child:
                    controller.isLoading.value
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                          controller.monthlyRedeemCount.value >= 2
                              ? "Monthly Limit Reached"
                              : "Submit Redeem Request",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodChip(
    String label,
    String value,
    RedeemRequestController controller,
  ) {
    final isSelected = controller.paymentMethod.value == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.paymentMethod.value = value,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? Colors.green.shade700 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.green : Colors.grey.shade300,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}
