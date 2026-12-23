import 'package:shopfinder/app/widgets/form_controller_state.dart';
/*import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'wallet_debit_controller.dart';

class WalletWithdrawSheet extends StatelessWidget {
  const WalletWithdrawSheet({super.key});

  static void show() {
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
    final c = Get.put(WalletDebitController());
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Obx(() => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Withdraw Wallet Money', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Available: ₹${c.availableBalance.value.toStringAsFixed(2)}   Locked: ₹${c.lockedBalance.value.toStringAsFixed(2)}'),
              Text('Minimum ₹${c.minWithdraw.value.toStringAsFixed(0)} • Auto up to ₹${c.autoLimit.value.toStringAsFixed(0)} • ${c.maxPerMonth.value}/month'),
              const SizedBox(height: 16),
              TextField(
                controller: c.amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ ', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'upi', label: Text('UPI')),
                  ButtonSegment(value: 'bank', label: Text('Bank')),
                ],
                selected: {c.paymentMethod.value},
                onSelectionChanged: (v) => c.paymentMethod.value = v.first,
              ),
              const SizedBox(height: 12),
              if (c.paymentMethod.value == 'upi')
                TextField(
                  controller: c.upiController,
                  decoration: const InputDecoration(labelText: 'UPI ID', hintText: 'name@bank', border: OutlineInputBorder()),
                )
              else ...[
                TextField(controller: c.holderController, decoration: const InputDecoration(labelText: 'Account Holder Name', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: c.accountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Account Number', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: c.ifscController, decoration: const InputDecoration(labelText: 'IFSC Code', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: c.branchController, decoration: const InputDecoration(labelText: 'Branch Name Optional', border: OutlineInputBorder())),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: c.isSubmitting.value ? null : c.submitWithdrawal,
                  icon: c.isSubmitting.value
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.account_balance_wallet_outlined),
                  label: Text(c.isSubmitting.value ? 'Submitting...' : 'Submit Withdrawal'),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Security: payout is created only after server audit validates referral credits of ₹50, ₹40, and ₹10.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        )),
      ),
    );
  }
}
*/
///  Code with UPI -Bank details  verification and save
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'wallet_debit_controller.dart';

class WalletWithdrawShee extends StatefulWidget {
  const WalletWithdrawShee({super.key});

  static void show() {
    Get.bottomSheet(
      const WalletWithdrawShee(),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
    );
  }

  @override
  State<WalletWithdrawShee> createState() => _WalletWithdrawSheeState();
}

class _WalletWithdrawSheeState
    extends FormControllerState<WalletWithdrawShee, WalletDebitControlle> {
  @override
  WalletDebitControlle createController() => WalletDebitControlle();

  @override
  Widget build(BuildContext context) {
    final c = controller;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Obx(
              () => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Withdraw Wallet Money',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Text(
                  'Available: ₹${c.availableBalance.value.toStringAsFixed(2)}   '
                      'Locked: ₹${c.lockedBalance.value.toStringAsFixed(2)}',
                ),

                Text(
                  'Minimum ₹${c.minWithdraw.value.toStringAsFixed(0)} • '
                      'Auto up to ₹${c.autoLimit.value.toStringAsFixed(0)} • '
                      '${c.maxPerMonth.value}/month',
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: c.amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 12),

                if (c.savedMethods.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    value: c.selectedMethodId.value.isEmpty
                        ? null
                        : c.selectedMethodId.value,
                    decoration: const InputDecoration(
                      labelText: 'Select Saved Verified Method',
                      border: OutlineInputBorder(),
                    ),
                    items: c.savedMethods.map((m) {
                      final type = m['type'] ?? '';

                      final label = type == 'upi'
                          ? '${m['upiId']} • ${m['accountHolderName']}'
                          : '${m['accountNumberMasked']} • ${m['ifsc']} • ${m['accountHolderName']}';

                      return DropdownMenuItem<String>(
                        value: m['id'],
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: c.selectSavedMethod,
                  ),

                  const SizedBox(height: 10),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: c.clearSelectedMethod,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Use New Details'),
                    ),
                  ),

                  const SizedBox(height: 8),
                ],

                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'upi', label: Text('UPI')),
                    ButtonSegment(value: 'bank', label: Text('Bank')),
                  ],
                  selected: {c.paymentMethod.value},
                  onSelectionChanged: (v) {
                    c.paymentMethod.value = v.first;
                    c.clearSelectedMethod();
                  },
                ),

                const SizedBox(height: 12),

                if (c.paymentMethod.value == 'upi')
                  TextField(
                    controller: c.upiController,
                    decoration: const InputDecoration(
                      labelText: 'UPI ID',
                      hintText: 'name@bank',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => c.clearSelectedMethod(),
                  )
                else ...[
                  TextField(
                    controller: c.holderController,
                    decoration: const InputDecoration(
                      labelText: 'Account Holder Name',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => c.clearSelectedMethod(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: c.accountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Account Number',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => c.clearSelectedMethod(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: c.ifscController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'IFSC Code',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => c.clearSelectedMethod(),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: c.branchController,
                    decoration: const InputDecoration(
                      labelText: 'Branch Name Optional',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => c.clearSelectedMethod(),
                  ),
                ],

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: c.isVerifying.value
                        ? null
                        : c.verifyAndSavePayoutMethod,
                    icon: c.isVerifying.value
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.verified_user_outlined),
                    label: Text(
                      c.isVerifying.value
                          ? 'Verifying...'
                          : 'Verify & Save Details',
                    ),
                  ),
                ),

                if (c.verifiedName.value.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.green),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Verified Name: ${c.verifiedName.value}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: c.isSubmitting.value
                        ? null
                        : c.submitWithdrawal,
                    icon: c.isSubmitting.value
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.account_balance_wallet_outlined),
                    label: Text(
                      c.isSubmitting.value
                          ? 'Submitting...'
                          : 'Submit Withdrawal',
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Security: payout is created only after server audit validates referral credits of ₹50, ₹40, and ₹10.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}