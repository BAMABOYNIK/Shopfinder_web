import 'package:shopfinder/app/utils/document_id.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WalletDebitController extends GetxController {
  final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  bool get _active => !isClosed && validDocumentId(uid) &&
      FirebaseAuth.instance.currentUser?.uid == uid;

  final amountController = TextEditingController();
  final upiController = TextEditingController();
  final accountController = TextEditingController();
  final ifscController = TextEditingController();
  final holderController = TextEditingController();
  final branchController = TextEditingController();
  final phoneController = TextEditingController();

  final paymentMethod = 'bank'.obs;
  final walletBalance = 0.0.obs;
  final availableBalance = 0.0.obs;
  final lockedBalance = 0.0.obs;
  final minWithdraw = 100.0.obs;
  final autoLimit = 500.0.obs;
  final verificationFee = 2.0.obs;
  final unionManualVerification = true.obs;
  final maxPerMonth = 3.obs;
  final maxBeneficiaries = 4.obs;
  final isSubmitting = false.obs;
  final isVerifying = false.obs;
  final isManagingMethod = false.obs;
  final showNewMethodForm = false.obs;
  final savedMethods = <Map<String, dynamic>>[].obs;
  final selectedMethodId = ''.obs;
  final verifiedName = ''.obs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _walletSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _settingsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _methodsSub;

  @override
  void onInit() {
    super.onInit();
    if (!_active) return;
    _listenWallet();
    _listenSettings();
    _listenSavedMethods();
  }

  void _onWalletError(Object error) {
    if (!_active) return;
    availableBalance.value = 0;
    Get.snackbar('Wallet unavailable', 'Close and reopen the wallet to retry.');
  }

  void _listenWallet() {
    _walletSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((doc) {
      if (!_active) return;
      final data = doc.data() ?? {};
      walletBalance.value = (data['walletBalance'] ?? 0).toDouble();
      availableBalance.value =
          (data['availableWalletBalance'] ?? data['walletBalance'] ?? 0)
              .toDouble();
      lockedBalance.value = (data['lockedWalletBalance'] ?? 0).toDouble();
    }, onError: _onWalletError);
  }

  void _listenSettings() {
    _settingsSub = FirebaseFirestore.instance
        .collection('walletSettings')
        .doc('default')
        .snapshots()
        .listen((doc) {
      if (!_active) return;
      final data = doc.data() ?? {};
      minWithdraw.value = (data['minWithdrawAmount'] ?? 100).toDouble();
      autoLimit.value = (data['autoPayoutLimit'] ?? 500).toDouble();
      verificationFee.value = (data['verificationFee'] ?? 2).toDouble();
      unionManualVerification.value = true;
      maxPerMonth.value =
          (data['maxWithdrawalsPerMonth'] ?? 3).toInt();
      maxBeneficiaries.value =
          (data['maxActiveBeneficiaries'] ?? 4).toInt();
    }, onError: _onWalletError);
  }

  void _listenSavedMethods() {
    _methodsSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('payoutMethods')
        .where('active', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
      if (!_active) return;
      final values = snapshot.docs.map((doc) {
        return <String, dynamic>{'id': doc.id, ...doc.data()};
      }).where((method) => method['type'] == 'bank').toList()
        ..sort((a, b) {
          if (a['isDefault'] == true && b['isDefault'] != true) return -1;
          if (b['isDefault'] == true && a['isDefault'] != true) return 1;
          final aTime = a['lastUsedAt'] as Timestamp?;
          final bTime = b['lastUsedAt'] as Timestamp?;
          return (bTime?.millisecondsSinceEpoch ?? 0)
              .compareTo(aTime?.millisecondsSinceEpoch ?? 0);
        });

      savedMethods.assignAll(values);

      if (values.isEmpty) {
        selectedMethodId.value = '';
        showNewMethodForm.value = true;
        return;
      }

      final stillExists =
          values.any((method) => method['id'] == selectedMethodId.value);
      if (!stillExists) {
        final defaultMethod = values.firstWhereOrNull(
              (method) => method['isDefault'] == true,
            ) ??
            values.first;
        selectSavedMethod(defaultMethod['id'] as String);
      }
    }, onError: _onWalletError);
  }

  Map<String, dynamic>? get selectedMethod => savedMethods.firstWhereOrNull(
        (method) => method['id'] == selectedMethodId.value,
      );

  String methodLabel(Map<String, dynamic> method) {
    final name = (method['accountHolderName'] ?? '').toString();
    if (method['type'] == 'upi') {
      return '${method['upiIdMasked'] ?? 'UPI'} • $name';
    }
    return '${method['accountNumberMasked'] ?? 'Bank'} • '
        '${method['ifsc'] ?? ''} • $name';
  }

  void selectSavedMethod(String? methodId) {
    if (methodId == null) return;
    final method =
        savedMethods.firstWhereOrNull((value) => value['id'] == methodId);
    if (method == null) return;
    selectedMethodId.value = methodId;
    paymentMethod.value = (method['type'] ?? 'bank').toString();
    verifiedName.value = (method['accountHolderName'] ?? '').toString();
    showNewMethodForm.value = false;
  }

  void startAddingMethod() {
    if (savedMethods.length >= maxBeneficiaries.value) {
      Get.snackbar(
        'Beneficiary limit reached',
        'Delete one saved beneficiary before adding another.',
        backgroundColor: Colors.orange.shade100,
      );
      return;
    }
    selectedMethodId.value = '';
    verifiedName.value = '';
    showNewMethodForm.value = true;
  }

  void cancelAddingMethod() {
    showNewMethodForm.value = false;
    final fallback = savedMethods.firstWhereOrNull(
          (method) => method['isDefault'] == true,
        ) ??
        (savedMethods.isEmpty ? null : savedMethods.first);
    if (fallback != null) selectSavedMethod(fallback['id'] as String);
  }

  Future<void> verifyAndSavePayoutMethod() async {
    if (!_active) return;
    if (savedMethods.length >= maxBeneficiaries.value) {
      Get.snackbar(
        'Beneficiary limit reached',
        'Maximum ${maxBeneficiaries.value} active beneficiaries are allowed.',
      );
      return;
    }

    final payload = <String, dynamic>{
      'paymentMethod': paymentMethod.value,
    };

    if (paymentMethod.value == 'bank') {
      final account = accountController.text.replaceAll(' ', '');
      final ifsc = ifscController.text.trim().toUpperCase();
      final holder = holderController.text.trim();
      if (!RegExp(r'^\d{6,24}$').hasMatch(account)) {
        Get.snackbar('Invalid account', 'Enter a 6–24 digit account number.');
        return;
      }
      if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(ifsc)) {
        Get.snackbar('Invalid IFSC', 'Enter a valid 11-character IFSC code.');
        return;
      }
      if (holder.length < 2) {
        Get.snackbar('Name required', 'Enter the account holder name.');
        return;
      }
      payload.addAll({
        'accountNumber': account,
        'ifsc': ifsc,
        'accountHolderName': holder,
        'branchName': branchController.text.trim(),
        'phone': phoneController.text.trim(),
      });
    } else {
      final upi = upiController.text.trim().toLowerCase();
      if (!RegExp(r'^[\w.-]{2,256}@[a-zA-Z]{2,64}$').hasMatch(upi)) {
        Get.snackbar('Invalid UPI', 'Enter a valid UPI ID.');
        return;
      }
      payload.addAll({
        'upiId': upi,
        'accountHolderName': holderController.text.trim(),
      });
    }

    try {
      isVerifying.value = true;
      final result = await FirebaseFunctions.instance
          .httpsCallable('savePayoutMethod')
          .call(payload);
      if (!_active) return;
      final data = Map<String, dynamic>.from(result.data as Map);
      selectedMethodId.value =
          (data['methodId'] ?? data['beneficiaryId'] ?? '').toString();
      verifiedName.value = (data['accountHolderName'] ?? '').toString();
      showNewMethodForm.value = false;
      _clearMethodForm();

      final charged = (data['verificationFeeCharged'] ?? 0).toDouble();
      final isPending = data['verified'] != true;
      Get.snackbar(
        isPending ? 'Bank verification queued' : 'Bank account verified',
        isPending
            ? 'Bank details saved. Monomart will verify this account via a ₹1 '
              'Union Bank transfer. Withdrawals are available after confirmation.'
            : data['alreadyVerified'] == true
                ? 'Previously verified beneficiary reused; no new fee.'
                : 'Verified as ${verifiedName.value}. Fee charged: '
                  '₹${charged.toStringAsFixed(2)}.',
        backgroundColor: isPending ? Colors.orange.shade100 : Colors.green.shade100,
      );
    } on FirebaseFunctionsException catch (error) {
      Get.snackbar(
        'Verification failed',
        error.message ?? error.code,
        backgroundColor: Colors.red.shade100,
      );
    } finally {
      isVerifying.value = false;
    }
  }

  Future<void> setDefaultMethod(String methodId) async {
    if (!_active) return;
    try {
      isManagingMethod.value = true;
      await FirebaseFunctions.instance
          .httpsCallable('setDefaultPayoutMethod')
          .call({'methodId': methodId});
      Get.snackbar('Default updated', 'Default beneficiary changed.');
    } on FirebaseFunctionsException catch (error) {
      Get.snackbar('Update failed', error.message ?? error.code);
    } finally {
      isManagingMethod.value = false;
    }
  }

  Future<void> deleteMethod(String methodId) async {
    if (!_active) return;
    final confirmed = await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Delete beneficiary?'),
            content: const Text(
              'The account will be disabled. You can add another beneficiary afterward.',
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;

    try {
      isManagingMethod.value = true;
      await FirebaseFunctions.instance
          .httpsCallable('deletePayoutMethod')
          .call({'methodId': methodId});
      Get.snackbar('Deleted', 'Beneficiary removed.');
    } on FirebaseFunctionsException catch (error) {
      Get.snackbar('Delete failed', error.message ?? error.code);
    } finally {
      isManagingMethod.value = false;
    }
  }

  Future<void> submitWithdrawal() async {
    if (!_active) return;
    final amount = double.tryParse(amountController.text.trim()) ?? 0;
    if (amount < minWithdraw.value) {
      Get.snackbar(
        'Invalid amount',
        'Minimum withdrawal is ₹${minWithdraw.value.toStringAsFixed(0)}.',
      );
      return;
    }
    if (amount > availableBalance.value) {
      Get.snackbar(
        'Insufficient balance',
        'Available balance is ₹${availableBalance.value.toStringAsFixed(2)}.',
      );
      return;
    }
    final method = selectedMethod;
    if (method == null || method['verified'] != true) {
      Get.snackbar(
        'Verification required',
        'Select a saved verified beneficiary.',
      );
      return;
    }
    try {
      isSubmitting.value = true;
      final result = await FirebaseFunctions.instance
          .httpsCallable('createWithdrawRequest')
          .call({
        'amount': amount,
        'savedMethodId': selectedMethodId.value,
      });
      if (!_active) return;
      final data = Map<String, dynamic>.from(result.data as Map);
      amountController.clear();
      Get.back();
      Get.snackbar(
        'Request submitted',
        data['message'] ??
            'Withdrawal request created for Union Bank transfer.',
        backgroundColor: Colors.green.shade100,
      );
    } on FirebaseFunctionsException catch (error) {
      Get.snackbar(
        'Withdrawal failed',
        error.message ?? error.code,
        backgroundColor: Colors.red.shade100,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  void _clearMethodForm() {
    upiController.clear();
    accountController.clear();
    ifscController.clear();
    holderController.clear();
    branchController.clear();
    phoneController.clear();
  }

  @override
  void onClose() {
    _walletSub?.cancel();
    _settingsSub?.cancel();
    _methodsSub?.cancel();
    amountController.dispose();
    upiController.dispose();
    accountController.dispose();
    ifscController.dispose();
    holderController.dispose();
    branchController.dispose();
    phoneController.dispose();
    super.onClose();
  }
}
