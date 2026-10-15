import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/models/CombinedHistoryItem.dart';
import '../../../data/models/redeem_request_model.dart';
import '../../../data/models/referal_model.dart';
import '../../../data/services/user_global.dart';
import '../../../utils/app_helpers.dart';

class ReferralServicesController extends GetxController {
  final String currentUserUid = FirebaseAuth.instance.currentUser!.uid;

  // Tabs
  final RxInt currentTab = 0.obs;

  RxString? referralCode;
  RxString? referralLink;

  // Wallet + Stats
  final RxDouble walletBalance = 0.0.obs;
  final RxDouble totalEarnings = 0.0.obs;
  final RxInt totalReferrals = 0.obs;

  // History
  final RxInt visibleItemsCount = 10.obs;

  final RxList<ReferralEarning> referralHistory = <ReferralEarning>[].obs;
  final RxList<ReferralEarning> filteredReferralHistory =
      <ReferralEarning>[].obs;

  final RxList<RedeemRequestModel> redeemHistory = <RedeemRequestModel>[].obs;
  final RxList<CombinedHistoryItem> combinedHistory =
      <CombinedHistoryItem>[].obs;
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    _initializeReferralData();
    _setupFirebaseListeners();
  }

  void _initializeReferralData() {
    String code = UserGlobal.instance.referralCode?.trim() ?? '';

    if (code.isEmpty || code == 'null' || code.length < 3) {
      code = "SHOPFINDER2026";
    }

    referralCode = code.obs;
    referralLink = "https://shopapp-cf253.web.app/register?ref_code=$code".obs;
  }

  void _setupFirebaseListeners() {
    // Wallet
    FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserUid)
        .snapshots()
        .listen((snapshot) {
          if (snapshot.exists) {
            final data = snapshot.data()!;
            walletBalance.value = (data['walletBalance'] ?? 0.0).toDouble();
            totalEarnings.value = (data['totalEarnings'] ?? 0.0).toDouble();
            totalReferrals.value =
                (data['directReferralsCount'] ?? 0) +
                (data['indirectReferralsCount'] ?? 0);
          }
        });

    // Referral History (🔥 ONLY ONE FIRESTORE CALL)
    FirebaseFirestore.instance
        .collection('referralEarnings')
        .where('referrerUid', isEqualTo: currentUserUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
          final list =
              snapshot.docs
                  .map((doc) => ReferralEarning.fromFirestore(doc))
                  .toList();

          referralHistory.assignAll(list);

          // ✅ Important for search
          filteredReferralHistory.assignAll(list);
          _mergeHistory();
        });

    // Redeem History
    FirebaseFirestore.instance
        .collection('redeemRequests')
        .where('userUid', isEqualTo: currentUserUid)
        .orderBy('requestedAt', descending: true)
        .snapshots()
        .listen((snapshot) {
          redeemHistory.value =
              snapshot.docs
                  .map((doc) => RedeemRequestModel.fromFirestore(doc))
                  .toList();
          _mergeHistory();
        });
  }

  // 🔍 Search (LOCAL ONLY)
  void filterReferralHistory(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (query.isEmpty) {
        filteredReferralHistory.assignAll(referralHistory);
      } else {
        filteredReferralHistory.assignAll(
          referralHistory.where(
            (item) =>
                (item.fromShopName.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ||
                    item.referrerName.toLowerCase().contains(
                      query.toLowerCase(),
                    ) ||
                    item.type.toLowerCase().contains(query.toLowerCase())),
          ),
        );
      }
    });
  }

  Future<void> copyReferralCode() async {
    await Clipboard.setData(ClipboardData(text: referralCode!.value));
    AppHelpers.showSuccess(message: "Referral code copied");
  }

  Future<void> copyReferralLink() async {
    await Clipboard.setData(ClipboardData(text: referralLink!.value));
    AppHelpers.showSuccess(message: "Referral link copied");
  }

  void _mergeHistory() {
    final List<CombinedHistoryItem> list = [];

    // Earnings
    for (var e in referralHistory) {
      list.add(
        CombinedHistoryItem(
          type: HistoryType.earning,
          date: e.createdAt,
          amount: e.amount.toDouble(),
          status: e.status,
          earning: e,
        ),
      );
    }

    // Redeems
    for (var r in redeemHistory) {
      list.add(
        CombinedHistoryItem(
          type: HistoryType.redeem,
          date: r.requestedAt,
          amount: r.amount,
          status: r.status,
          redeem: r,
        ),
      );
    }

    // Sort latest first
    list.sort((a, b) => b.date.compareTo(a.date));

    combinedHistory.assignAll(list);
  }

  @override
  void onClose() {
    // TODO: implement onClose
    _debounce?.cancel();
    super.onClose();
  }
}
