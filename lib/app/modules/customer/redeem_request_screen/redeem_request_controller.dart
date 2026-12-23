import 'dart:async';
import 'package:shopfinder/app/utils/document_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../utils/app_helpers.dart';

class RedeemRequestController extends GetxController {
  final String currentUserUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _balanceWatch;
  bool get _active => !isClosed && validDocumentId(currentUserUid) &&
      currentUserUid == FirebaseAuth.instance.currentUser?.uid;
  final RxBool showPaymentSection = false.obs;
  final RxDouble walletBalance = 0.0.obs;
  final TextEditingController amountController = TextEditingController();

  final TextEditingController upiIdController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController ifscController = TextEditingController();
  final TextEditingController holderNameController = TextEditingController();
  final TextEditingController branchController = TextEditingController();

  final RxString paymentMethod = 'upi'.obs;
  final RxBool isLoading = false.obs;
  final RxInt monthlyRedeemCount = 0.obs;

  final double minAmount = 100.0;
  final double maxAmount = 500.0;

  @override
  void onInit() {
    super.onInit();
    if (!_active) return;
    _fetchWalletBalance();
    _fetchMonthlyRedeemCount().catchError((Object error) {
      if (_active) AppHelpers.showError(message: 'Unable to load request history.');
    });
  }

  void _fetchWalletBalance() {
    _balanceWatch?.cancel();
    _balanceWatch = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserUid)
        .snapshots()
        .listen((snapshot) {
      if (_active && snapshot.exists) {
        walletBalance.value =
            (snapshot.data()?['availableWalletBalance'] ??
                    snapshot.data()?['walletBalance'] ??
                    0.0)
                .toDouble();
      }
    }, onError: (Object error) {
      if (_active) walletBalance.value = 0;
    });
  }

  Future<void> _fetchMonthlyRedeemCount() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final snapshot = await FirebaseFirestore.instance
        .collection('redeemRequests')
        .where('userUid', isEqualTo: currentUserUid)
        .where(
          'requestedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
        )
        .get();
    if (_active) monthlyRedeemCount.value = snapshot.docs.length;
  }

  bool get canRequestRedeem =>
      walletBalance.value >= minAmount && monthlyRedeemCount.value < 3;

  Future<void> requestRedeem() async {
    if (!_active || isLoading.value || !canRequestRedeem) return;

    final amount = double.tryParse(amountController.text.trim()) ?? 0;
    if (amount < minAmount || amount > maxAmount) {
      AppHelpers.showError(message: 'Amount must be between ₹100 - ₹500');
      return;
    }

    final methodPayload = <String, dynamic>{
      'paymentMethod': paymentMethod.value,
    };

    if (paymentMethod.value == 'upi') {
      final upi = upiIdController.text.trim().toLowerCase();
      if (!RegExp(r'^[\w.-]{2,256}@[a-zA-Z]{2,64}$').hasMatch(upi)) {
        AppHelpers.showError(message: 'Please enter a valid UPI ID');
        return;
      }
      methodPayload.addAll({
        'upiId': upi,
        'accountHolderName': holderNameController.text.trim(),
      });
    } else {
      final account = accountNumberController.text.replaceAll(' ', '');
      final ifsc = ifscController.text.trim().toUpperCase();
      final holder = holderNameController.text.trim();
      if (!RegExp(r'^\d{6,24}$').hasMatch(account) ||
          !RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(ifsc) ||
          holder.length < 2) {
        AppHelpers.showError(message: 'Please enter valid bank details');
        return;
      }
      methodPayload.addAll({
        'accountNumber': account,
        'ifsc': ifsc,
        'accountHolderName': holder,
        'branchName': branchController.text.trim(),
      });
    }

    isLoading.value = true;
    try {
      final methodResult = await FirebaseFunctions.instance
          .httpsCallable('savePayoutMethod')
          .call(methodPayload);
      final methodData = Map<String, dynamic>.from(methodResult.data as Map);
      final methodId =
          (methodData['methodId'] ?? methodData['beneficiaryId'] ?? '').toString();
      if (methodId.isEmpty) {
        throw StateError('Verified payout method was not returned.');
      }

      if (!_active) return;
      final withdrawResult = await FirebaseFunctions.instance
          .httpsCallable('createWithdrawRequest')
          .call({'amount': amount, 'savedMethodId': methodId});
      final withdrawData =
          Map<String, dynamic>.from(withdrawResult.data as Map);

      if (!_active) return;
      // A refresh failure must not make a completed withdrawal look failed.
      try {
        await _fetchMonthlyRedeemCount();
      } catch (_) {
        if (_active) monthlyRedeemCount.value++;
      }
      if (!_active) return;
      if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
        Get.back();
      }
      AppHelpers.showSuccess(
        message: (withdrawData['message'] ?? 'Redeem request submitted securely.')
            .toString(),
        durationSeconds: 5,
      );
      _clearFields();
    } on FirebaseFunctionsException catch (e) {
      AppHelpers.showError(message: e.message ?? e.code);
    } catch (e) {
      AppHelpers.showError(message: 'Failed to submit request: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _clearFields() {
    amountController.clear();
    upiIdController.clear();
    accountNumberController.clear();
    ifscController.clear();
    holderNameController.clear();
    branchController.clear();
    showPaymentSection.value = false;
  }

  @override
  void onClose() {
    _balanceWatch?.cancel();
    amountController.dispose();
    upiIdController.dispose();
    accountNumberController.dispose();
    ifscController.dispose();
    holderNameController.dispose();
    branchController.dispose();
    super.onClose();
  }
}
