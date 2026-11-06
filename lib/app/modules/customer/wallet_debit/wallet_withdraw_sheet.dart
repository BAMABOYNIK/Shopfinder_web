/*import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'wallet_debit_controller.dart';

class WalletWithdrawSheet extends StatelessWidget {
  const WalletWithdrawSheet({super.key});

  static void show() {
    if (Get.isRegistered<WalletDebitController>()) {
      Get.delete<WalletDebitController>();
    }
    Get.bottomSheet(
      const WalletWithdrawSheet(),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(WalletDebitController());

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: .85,
        minChildSize: .55,
        maxChildSize: .95,
        builder: (context, scrollController) => Obx(
          () => ListView(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Withdraw Wallet Money',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    '${controller.savedMethods.length}/${controller.maxBeneficiaries.value}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Available: ₹${controller.availableBalance.value.toStringAsFixed(2)}'
                '   Locked: ₹${controller.lockedBalance.value.toStringAsFixed(2)}',
              ),
              Text(
                'Minimum ₹${controller.minWithdraw.value.toStringAsFixed(0)} • '
                'Auto up to ₹${controller.autoLimit.value.toStringAsFixed(0)} • '
                '${controller.maxPerMonth.value}/month',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller.amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Withdrawal amount',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              if (controller.savedMethods.isNotEmpty) ...[
                const Text(
                  'Saved bank beneficiaries',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...controller.savedMethods.map((method) {
                  final selected =
                      controller.selectedMethodId.value == method['id'];
                  return Card(
                    color: selected ? Colors.green.shade50 : null,
                    child: ListTile(
                      onTap: () =>
                          controller.selectSavedMethod(method['id'] as String),
                      leading: Icon(
                        method['type'] == 'bank'
                            ? Icons.account_balance
                            : Icons.qr_code_2,
                      ),
                      title: Text(controller.methodLabel(method)),
                      subtitle: Row(
                        children: [
                          if (method['verified'] == true)
                            const Text('Verified', style: TextStyle(color: Colors.green)),
                          if (method['verified'] != true)
                            Text(
                              method['verificationStatus'] == 'not_verified'
                                  ? 'Not verified' : 'Verification pending',
                              style: const TextStyle(color: Colors.orange),
                            ),
                          if (method['isDefault'] == true)
                            const Text(' • Default'),
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        enabled: !controller.isManagingMethod.value,
                        onSelected: (action) {
                          if (action == 'default') {
                            controller.setDefaultMethod(method['id'] as String);
                          } else if (action == 'delete') {
                            controller.deleteMethod(method['id'] as String);
                          }
                        },
                        itemBuilder: (_) => [
                          if (method['isDefault'] != true)
                            const PopupMenuItem(
                              value: 'default',
                              child: Text('Set as default'),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
              ],
              if (!controller.showNewMethodForm.value)
                OutlinedButton.icon(
                  onPressed: controller.startAddingMethod,
                  icon: const Icon(Icons.add),
                  label: const Text('Add new beneficiary'),
                ),
              if (controller.showNewMethodForm.value) ...[
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Add beneficiary for verification',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (controller.savedMethods.isNotEmpty)
                      TextButton(
                        onPressed: controller.cancelAddingMethod,
                        child: const Text('Cancel'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'bank',
                      label: Text('Bank'),
                      icon: Icon(Icons.account_balance),
                    ),
                    ButtonSegment(
                      value: 'upi',
                      label: Text('UPI'),
                      icon: Icon(Icons.qr_code_2),
                    ),
                  ],
                  selected: {controller.paymentMethod.value},
                  onSelectionChanged: (value) {
                    if (controller.unionManualVerification.value && value.first == 'upi') {
                      Get.snackbar('Bank only', 'Union Bank manual verification supports bank accounts only.');
                      return;
                    }
                    controller.paymentMethod.value = value.first;
                  },
                ),
                const SizedBox(height: 12),
                if (controller.paymentMethod.value == 'bank') ...[
                  TextField(
                    controller: controller.holderController,
                    decoration: const InputDecoration(
                      labelText: 'Account holder name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller.accountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Account number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller.ifscController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'IFSC code',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller.phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller.branchController,
                    decoration: const InputDecoration(
                      labelText: 'Branch name (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ] else
                  TextField(
                    controller: controller.upiController,
                    decoration: const InputDecoration(
                      labelText: 'UPI ID',
                      hintText: 'name@bank',
                      border: OutlineInputBorder(),
                    ),
                  ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                 /* child: Text(
                    'One-time verification fee: '
                    '₹${controller.verificationFee.value.toStringAsFixed(2)}. '
                    'The same verified beneficiary is reused free of charge.',
                    style: const TextStyle(fontSize: 12),
                  ),*/

                  child: Text(
                    controller.unionManualVerification.value
                        ? 'Bank verification will be performed through a ₹1 Union Bank '
                          'transfer after the admin processes the batch. No automatic '
                          'bank verification is performed.'
                        : 'One-time verification fee: '
                          '₹${controller.verificationFee.value.toStringAsFixed(2)}. '
                          'Bank verification is securely handled by the configured provider.',
                    style: const TextStyle(fontSize: 12),
                  ),

                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: controller.isVerifying.value
                      ? null
                      : controller.verifyAndSavePayoutMethod,
                  icon: controller.isVerifying.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.verified_user_outlined),
                  label: Text(
                    controller.isVerifying.value
                        ? controller.unionManualVerification.value ? 'Saving…' : 'Verifying…'
                        : controller.unionManualVerification.value ? 'Submit for verification' : 'Verify & save',
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: controller.isSubmitting.value ||
                        controller.showNewMethodForm.value
                    ? null
                    : controller.submitWithdrawal,
                icon: controller.isSubmitting.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.account_balance_wallet_outlined),
                label: Text(
                  controller.isSubmitting.value
                      ? 'Submitting…'
                      : 'Submit withdrawal',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Verified bank and UPI beneficiaries are paid securely through '
                'Bulkpe. Security and referral-ledger checks run on the server.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
*/

// cODE IS DEPRICATED UNTIL REDDEM SERVICE ACTIVATED
// UNCOMMENT UPPER CODE WHEN SERVICE AVAILABLE

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'wallet_debit_controller.dart';

class WalletWithdrawSheet extends StatelessWidget {
  const WalletWithdrawSheet({super.key});

  static void show() {
    if (Get.isRegistered<WalletDebitController>()) {
      Get.delete<WalletDebitController>();
    }
    Get.bottomSheet(
      const WalletWithdrawSheet(),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isBottomSheetOpen == true) {
        Get.snackbar(
          'Redeem unavailable',
          'Redeem service is prohibited for some time.',
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.all(12),
          backgroundColor: Colors.red.shade700,
          colorText: Colors.white,
          icon: const Icon(Icons.info_outline, color: Colors.white),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(WalletDebitController());

    return SafeArea(
      child: AbsorbPointer(
        absorbing: true,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: .85,
          minChildSize: .55,
          maxChildSize: .95,
          builder: (context, scrollController) => Obx(
                () => ListView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Withdraw Wallet Money',
                        style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      '${controller.savedMethods.length}/${controller.maxBeneficiaries.value}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Available: ₹${controller.availableBalance.value.toStringAsFixed(2)}'
                      '   Locked: ₹${controller.lockedBalance.value.toStringAsFixed(2)}',
                ),
                Text(
                  'Minimum ₹${controller.minWithdraw.value.toStringAsFixed(0)} • '
                      'Auto up to ₹${controller.autoLimit.value.toStringAsFixed(0)} • '
                      '${controller.maxPerMonth.value}/month',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller.amountController,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Withdrawal amount',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (controller.savedMethods.isNotEmpty) ...[
                  const Text(
                    'Saved bank beneficiaries',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...controller.savedMethods.map((method) {
                    final selected =
                        controller.selectedMethodId.value == method['id'];
                    return Card(
                      color: selected ? Colors.green.shade50 : null,
                      child: ListTile(
                        onTap: () =>
                            controller.selectSavedMethod(method['id'] as String),
                        leading: Icon(
                          method['type'] == 'bank'
                              ? Icons.account_balance
                              : Icons.qr_code_2,
                        ),
                        title: Text(controller.methodLabel(method)),
                        subtitle: Row(
                          children: [
                            if (method['verified'] == true)
                              const Text('Verified', style: TextStyle(color: Colors.green)),
                            if (method['verified'] != true)
                              Text(
                                method['verificationStatus'] == 'not_verified'
                                    ? 'Not verified' : 'Verification pending',
                                style: const TextStyle(color: Colors.orange),
                              ),
                            if (method['isDefault'] == true)
                              const Text(' • Default'),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          enabled: !controller.isManagingMethod.value,
                          onSelected: (action) {
                            if (action == 'default') {
                              controller.setDefaultMethod(method['id'] as String);
                            } else if (action == 'delete') {
                              controller.deleteMethod(method['id'] as String);
                            }
                          },
                          itemBuilder: (_) => [
                            if (method['isDefault'] != true)
                              const PopupMenuItem(
                                value: 'default',
                                child: Text('Set as default'),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                ],
                if (!controller.showNewMethodForm.value)
                  OutlinedButton.icon(
                    onPressed: controller.startAddingMethod,
                    icon: const Icon(Icons.add),
                    label: const Text('Add new beneficiary'),
                  ),
                if (controller.showNewMethodForm.value) ...[
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Add beneficiary for verification',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (controller.savedMethods.isNotEmpty)
                        TextButton(
                          onPressed: controller.cancelAddingMethod,
                          child: const Text('Cancel'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'bank',
                        label: Text('Bank'),
                        icon: Icon(Icons.account_balance),
                      ),
                      ButtonSegment(
                        value: 'upi',
                        label: Text('UPI'),
                        icon: Icon(Icons.qr_code_2),
                      ),
                    ],
                    selected: {controller.paymentMethod.value},
                    onSelectionChanged: (value) {
                      if (controller.unionManualVerification.value && value.first == 'upi') {
                        Get.snackbar('Bank only', 'Union Bank manual verification supports bank accounts only.');
                        return;
                      }
                      controller.paymentMethod.value = value.first;
                    },
                  ),
                  const SizedBox(height: 12),
                  if (controller.paymentMethod.value == 'bank') ...[
                    TextField(
                      controller: controller.holderController,
                      decoration: const InputDecoration(
                        labelText: 'Account holder name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: controller.accountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Account number',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: controller.ifscController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'IFSC code',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: controller.phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile number',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: controller.branchController,
                      decoration: const InputDecoration(
                        labelText: 'Branch name (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ] else
                    TextField(
                      controller: controller.upiController,
                      decoration: const InputDecoration(
                        labelText: 'UPI ID',
                        hintText: 'name@bank',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    /* child: Text(
                    'One-time verification fee: '
                    '₹${controller.verificationFee.value.toStringAsFixed(2)}. '
                    'The same verified beneficiary is reused free of charge.',
                    style: const TextStyle(fontSize: 12),
                  ),*/

                    child: Text(
                      controller.unionManualVerification.value
                          ? 'Bank verification will be performed through a ₹1 Union Bank '
                            'transfer after the admin processes the batch. No automatic '
                            'bank verification is performed.'
                          : 'One-time verification fee: '
                            '₹${controller.verificationFee.value.toStringAsFixed(2)}. '
                            'Bank verification is securely handled by the configured provider.',
                      style: const TextStyle(fontSize: 12),
                    ),

                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: controller.isVerifying.value
                        ? null
                        : controller.verifyAndSavePayoutMethod,
                    icon: controller.isVerifying.value
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.verified_user_outlined),
                    label: Text(
                      controller.isVerifying.value
                          ? controller.unionManualVerification.value ? 'Saving…' : 'Verifying…'
                          : controller.unionManualVerification.value ? 'Submit for verification' : 'Verify & save',
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: controller.isSubmitting.value ||
                      controller.showNewMethodForm.value
                      ? null
                      : controller.submitWithdrawal,
                  icon: controller.isSubmitting.value
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.account_balance_wallet_outlined),
                  label: Text(
                    controller.isSubmitting.value
                        ? 'Submitting…'
                        : 'Submit withdrawal',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  controller.unionManualVerification.value
                      ? 'Verified bank accounts can be used for Union Bank '
                        'bulk payouts after admin confirmation. Security and '
                        'wallet-ledger checks run on the server.'
                      : 'Verified bank and UPI beneficiaries are paid through '
                        'the configured payout provider. Security checks run '
                        'on the server.',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

