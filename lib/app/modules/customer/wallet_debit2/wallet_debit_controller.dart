import 'package:shopfinder/app/utils/document_id.dart';
import 'dart:async';
/*
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WalletDebitController extends GetxController {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final amountController = TextEditingController();
  final upiController = TextEditingController();
  final accountController = TextEditingController();
  final ifscController = TextEditingController();
  final holderController = TextEditingController();
  final branchController = TextEditingController();

  final paymentMethod = 'upi'.obs;
  final walletBalance = 0.0.obs;
  final availableBalance = 0.0.obs;
  final lockedBalance = 0.0.obs;
  final minWithdraw = 100.0.obs;
  final autoLimit = 500.0.obs;
  final maxPerMonth = 3.obs;
  final isSubmitting = false.obs;

  @override
  void onInit() {
    super.onInit();
    _listenWallet();
    _listenSettings();
  }

  void _listenWallet() {
    FirebaseFirestore.instance.collection('users').doc(uid).snapshots().listen((doc) {
      final data = doc.data() ?? {};
      walletBalance.value = (data['walletBalance'] ?? 0).toDouble();
      availableBalance.value = (data['availableWalletBalance'] ?? data['walletBalance'] ?? 0).toDouble();
      lockedBalance.value = (data['lockedWalletBalance'] ?? 0).toDouble();
    });
  }

  void _listenSettings() {
    FirebaseFirestore.instance.collection('walletSettings').doc('default').snapshots().listen((doc) {
      final data = doc.data() ?? {};
      minWithdraw.value = (data['minWithdrawAmount'] ?? 100).toDouble();
      autoLimit.value = (data['autoPayoutLimit'] ?? 500).toDouble();
      maxPerMonth.value = (data['maxWithdrawalsPerMonth'] ?? 3).toInt();
    });
  }

  Future<void> submitWithdrawal() async {
    final amount = double.tryParse(amountController.text.trim()) ?? 0;
    if (amount < minWithdraw.value) {
      Get.snackbar('Invalid Amount', 'Minimum withdrawal is ₹${minWithdraw.value.toStringAsFixed(0)}');
      return;
    }
    if (amount > availableBalance.value) {
      Get.snackbar('Insufficient Balance', 'Available balance is ₹${availableBalance.value.toStringAsFixed(2)}');
      return;
    }

    final payload = <String, dynamic>{
      'amount': amount,
      'paymentMethod': paymentMethod.value,
    };

    if (paymentMethod.value == 'upi') {
      final upi = upiController.text.trim();
      if (!RegExp(r'^[\w.-]+@[\w.-]+$').hasMatch(upi)) {
        Get.snackbar('Invalid UPI', 'Enter a valid UPI ID');
        return;
      }
      payload['upiId'] = upi;
    } else {
      if (accountController.text.trim().isEmpty || ifscController.text.trim().isEmpty || holderController.text.trim().isEmpty) {
        Get.snackbar('Bank Details Required', 'Account number, IFSC and holder name are required');
        return;
      }
      payload['bank'] = {
        'accountNumber': accountController.text.trim(),
        'ifscCode': ifscController.text.trim().toUpperCase(),
        'accountHolderName': holderController.text.trim(),
        'branchName': branchController.text.trim(),
      };
    }

    try {
      isSubmitting.value = true;
      final result = await FirebaseFunctions.instance.httpsCallable('createWithdrawRequest').call(payload);
      amountController.clear();
      Get.back();
      Get.snackbar('Request Submitted', 'Withdrawal request created successfully. ID: ${result.data['requestId']}');
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar('Withdrawal Failed', e.message ?? e.code, backgroundColor: Colors.red.shade100);
    } catch (e) {
      Get.snackbar('Withdrawal Failed', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    amountController.dispose();
    upiController.dispose();
    accountController.dispose();
    ifscController.dispose();
    holderController.dispose();
    branchController.dispose();
    super.onClose();
  }
}
*/

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WalletDebitControlle extends GetxController {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  StreamSubscription? _wallet, _settings, _methods;
  bool get _active => !isClosed && validDocumentId(uid) &&
      FirebaseAuth.instance.currentUser?.uid == uid;

  final amountController = TextEditingController();
  final upiController = TextEditingController();
  final accountController = TextEditingController();
  final ifscController = TextEditingController();
  final holderController = TextEditingController();
  final branchController = TextEditingController();

  final paymentMethod = 'upi'.obs;

  final walletBalance = 0.0.obs;
  final availableBalance = 0.0.obs;
  final lockedBalance = 0.0.obs;
  final minWithdraw = 100.0.obs;
  final autoLimit = 500.0.obs;
  final maxPerMonth = 3.obs;

  final isSubmitting = false.obs;
  final isVerifying = false.obs;

  final savedMethods = <Map<String, dynamic>>[].obs;
  final selectedMethodId = ''.obs;
  final verifiedName = ''.obs;

  @override
  void onInit() {
    super.onInit();
    if (!_active) return;
    _listenWallet();
    _listenSettings();
    _listenSavedMethods();
  }

  void _listenWallet() {
    _wallet = FirebaseFirestore.instance.collection('users').doc(uid).snapshots().listen((doc) {
      final data = doc.data() ?? {};
      walletBalance.value = (data['walletBalance'] ?? 0).toDouble();
      availableBalance.value =
          (data['availableWalletBalance'] ?? data['walletBalance'] ?? 0).toDouble();
      lockedBalance.value = (data['lockedWalletBalance'] ?? 0).toDouble();
    });
  }

  void _listenSettings() {
    _settings = FirebaseFirestore.instance
        .collection('walletSettings')
        .doc('default')
        .snapshots()
        .listen((doc) {
      final data = doc.data() ?? {};
      minWithdraw.value = (data['minWithdrawAmount'] ?? 100).toDouble();
      autoLimit.value = (data['autoPayoutLimit'] ?? 500).toDouble();
      maxPerMonth.value = (data['maxWithdrawalsPerMonth'] ?? 3).toInt();
    });
  }

  void _listenSavedMethods() {
    _methods = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('payoutMethods')
        .where('active', isEqualTo: true)
        .orderBy('lastUsedAt', descending: true)
        .snapshots()
        .listen((snap) {
      savedMethods.value = snap.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();
    });
  }

  void selectSavedMethod(String? id) {
    if (id == null) return;

    final method = savedMethods.firstWhereOrNull((m) => m['id'] == id);
    if (method == null) return;

    selectedMethodId.value = id;
    paymentMethod.value = method['type'] ?? 'upi';
    verifiedName.value = method['accountHolderName'] ?? '';

    if (paymentMethod.value == 'upi') {
      upiController.text = method['upiId'] ?? '';
    } else {
      holderController.text = method['accountHolderName'] ?? '';
      accountController.clear();
      ifscController.text = method['ifsc'] ?? '';
      branchController.text = method['branchName'] ?? '';
    }
  }

  void clearSelectedMethod() {
    selectedMethodId.value = '';
    verifiedName.value = '';
  }

  Future<void> verifyAndSavePayoutMethod() async {
    if (!_active) return;
    try {
      isVerifying.value = true;

      final payload = <String, dynamic>{
        'paymentMethod': paymentMethod.value,
      };

      if (paymentMethod.value == 'upi') {
        final upi = upiController.text.trim();

        if (!RegExp(r'^[\w.-]+@[\w.-]+$').hasMatch(upi)) {
          Get.snackbar('Invalid UPI', 'Enter a valid UPI ID');
          return;
        }

        payload['upiId'] = upi;
      } else {
        final account = accountController.text.trim();
        final ifsc = ifscController.text.trim().toUpperCase();
        final holder = holderController.text.trim();

        if (account.isEmpty || ifsc.isEmpty || holder.isEmpty) {
          Get.snackbar(
            'Bank Details Required',
            'Account number, IFSC and holder name are required',
          );
          return;
        }

        payload['accountNumber'] = account;
        payload['ifsc'] = ifsc;
        payload['accountHolderName'] = holder;
        payload['branchName'] = branchController.text.trim();
      }

      final result = await FirebaseFunctions.instance
          .httpsCallable('savePayoutMethod')
          .call(payload);

      final data = Map<String, dynamic>.from(result.data);

      selectedMethodId.value = data['methodId'] ?? '';
      verifiedName.value = data['accountHolderName'] ?? '';

      Get.snackbar(
        'Verified',
        'Verified Name: ${verifiedName.value}',
        backgroundColor: Colors.green.shade100,
      );
    } on FirebaseFunctionsException catch (e) {
      verifiedName.value = '';
      selectedMethodId.value = '';
      Get.snackbar(
        'Verification Failed',
        e.message ?? e.code,
        backgroundColor: Colors.red.shade100,
      );
    } catch (e) {
      verifiedName.value = '';
      selectedMethodId.value = '';
      Get.snackbar(
        'Verification Failed',
        e.toString(),
        backgroundColor: Colors.red.shade100,
      );
    } finally {
      isVerifying.value = false;
    }
  }

 /* Future<void> submitWithdrawal() async {
    final amount = double.tryParse(amountController.text.trim()) ?? 0;

    if (amount < minWithdraw.value) {
      Get.snackbar(
        'Invalid Amount',
        'Minimum withdrawal is ₹${minWithdraw.value.toStringAsFixed(0)}',
      );
      return;
    }

    if (amount > availableBalance.value) {
      Get.snackbar(
        'Insufficient Balance',
        'Available balance is ₹${availableBalance.value.toStringAsFixed(2)}',
      );
      return;
    }

    if (selectedMethodId.value.isEmpty) {
      Get.snackbar(
        'Verification Required',
        'Please verify and save payout details first, or select a saved method.',
      );
      return;
    }

    final payload = <String, dynamic>{
      'amount': amount,
      'savedMethodId': selectedMethodId.value,
    };

    try {
      isSubmitting.value = true;

      final result = await FirebaseFunctions.instance
          .httpsCallable('createWithdrawRequest')
          .call(payload);

      if (!_active) return;
      amountController.clear();

      Get.back();

      Get.snackbar(
        'Request Submitted',
        'Withdrawal request created successfully. ID: ${result.data['requestId']}',
      );
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar(
        'Withdrawal Failed',
        e.message ?? e.code,
        backgroundColor: Colors.red.shade100,
      );
    } catch (e) {
      Get.snackbar(
        'Withdrawal Failed',
        e.toString(),
        backgroundColor: Colors.red.shade100,
      );
    } finally {
      isSubmitting.value = false;
    }
  }*/

 /* Future<void> submitWithdrawal() async {
    final amount = double.tryParse(amountController.text.trim()) ?? 0;

    if (amount < minWithdraw.value) {
      Get.snackbar(
        'Invalid Amount',
        'Minimum withdrawal is ₹${minWithdraw.value.toStringAsFixed(0)}',
      );
      return;
    }

    if (amount > availableBalance.value) {
      Get.snackbar(
        'Insufficient Balance',
        'Available balance is ₹${availableBalance.value.toStringAsFixed(2)}',
      );
      return;
    }

    final payload = <String, dynamic>{
      'amount': amount,
    };

    // If user selected saved account from dropdown
    if (selectedMethodId.value.isNotEmpty) {
      payload['savedMethodId'] = selectedMethodId.value;
    } else {
      // First-time manual entry
      payload['paymentMethod'] = paymentMethod.value;

      if (paymentMethod.value == 'upi') {
        final upi = upiController.text.trim();

        if (!RegExp(r'^[\w.-]+@[\w.-]+$').hasMatch(upi)) {
          Get.snackbar('Invalid UPI', 'Enter a valid UPI ID');
          return;
        }

        payload['upiId'] = upi;
        payload['accountHolderName'] = holderController.text.trim();
      } else {
        final account = accountController.text.trim();
        final ifsc = ifscController.text.trim().toUpperCase();
        final holder = holderController.text.trim();

        if (account.isEmpty || ifsc.isEmpty || holder.isEmpty) {
          Get.snackbar(
            'Bank Details Required',
            'Account number, IFSC and holder name are required',
          );
          return;
        }

        payload['accountNumber'] = account;
        payload['ifscCode'] = ifsc;
        payload['accountHolderName'] = holder;
        payload['branchName'] = branchController.text.trim();
      }
    }

    try {
      isSubmitting.value = true;

      final result = await FirebaseFunctions.instance
          .httpsCallable('createWithdrawRequest')
          .call(payload);

      if (!_active) return;
      amountController.clear();

      Get.back();

      Get.snackbar(
        'Request Submitted',
        'Withdrawal request created successfully. ID: ${result.data['requestId']}',
      );
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar(
        'Withdrawal Failed',
        e.message ?? e.code,
        backgroundColor: Colors.red.shade100,
      );
    } catch (e) {
      Get.snackbar(
        'Withdrawal Failed',
        e.toString(),
        backgroundColor: Colors.red.shade100,
      );
    } finally {
      isSubmitting.value = false;
    }
  }*/
  Future<void> submitWithdrawal() async {
    if (!_active) return;
    final amount = double.tryParse(amountController.text.trim()) ?? 0;

    if (amount < minWithdraw.value) {
      Get.snackbar(
        'Invalid Amount',
        'Minimum withdrawal is ₹${minWithdraw.value.toStringAsFixed(0)}',
      );
      return;
    }

    if (amount > availableBalance.value) {
      Get.snackbar(
        'Insufficient Balance',
        'Available balance is ₹${availableBalance.value.toStringAsFixed(2)}',
      );
      return;
    }

    final payload = <String, dynamic>{
      'amount': amount,
    };

    if (selectedMethodId.value.isNotEmpty) {
      payload['savedMethodId'] = selectedMethodId.value;
    } else {
      payload['paymentMethod'] = paymentMethod.value;

      if (paymentMethod.value == 'upi') {
        final upi = upiController.text.trim();

        if (!RegExp(r'^[\w.-]+@[\w.-]+$').hasMatch(upi)) {
          Get.snackbar('Invalid UPI', 'Enter a valid UPI ID');
          return;
        }

        payload['upiId'] = upi;
      } else {
        final account = accountController.text.trim();
        final ifsc = ifscController.text.trim().toUpperCase();
        final holder = holderController.text.trim();

        if (account.isEmpty || ifsc.isEmpty || holder.isEmpty) {
          Get.snackbar(
            'Bank Details Required',
            'Account number, IFSC and holder name are required',
          );
          return;
        }

        payload['accountNumber'] = account;
        payload['ifscCode'] = ifsc;
        payload['accountHolderName'] = holder;
        payload['branchName'] = branchController.text.trim();
      }
    }

    try {
      isSubmitting.value = true;

      final result = await FirebaseFunctions.instance
          .httpsCallable('createWithdrawRequest')
          .call(payload);

      if (!_active) return;
      amountController.clear();
      Get.back();

      final data = Map<String, dynamic>.from(result.data);

      Get.snackbar(
        'Request Submitted',
        data['message'] ??
            'Withdrawal request created. Security checks completed.',
        backgroundColor: Colors.green.shade100,
      );
    } on FirebaseFunctionsException catch (e) {
      Get.snackbar(
        'Withdrawal Failed',
        e.message ?? e.code,
        backgroundColor: Colors.red.shade100,
      );
    } catch (e) {
      Get.snackbar(
        'Withdrawal Failed',
        e.toString(),
        backgroundColor: Colors.red.shade100,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    _wallet?.cancel();
    _settings?.cancel();
    _methods?.cancel();
    amountController.dispose();
    upiController.dispose();
    accountController.dispose();
    ifscController.dispose();
    holderController.dispose();
    branchController.dispose();
    super.onClose();
  }
}
