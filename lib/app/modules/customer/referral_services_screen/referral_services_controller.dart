import 'package:shopfinder/app/utils/document_id.dart';
import '../resource_pages.dart';
import 'package:shopfinder/app/config/app_branding.dart';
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
  final String currentUserUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  // Tabs
  final RxInt currentTab = 0.obs;

  RxString? referralCode;
  RxString? referralLink;

  // Identity on the referral JPEG: owners see their shop name, other users
  // see their own name. All visible values come from their saved account.
  final RxBool referralHasShop = false.obs;
  final RxString referralCardName = ''.obs;
  String _activeCardShopId = '';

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
    if (!validDocumentId(currentUserUid)) {
      _setReferralCode('');
      historyBusy.value = false;
      return;
    }
    _initializeReferralData();
    _updateCardIdentity();
    _setupFirebaseListeners();
  }

  void _initializeReferralData() {
    _setReferralCode(UserGlobal.instance.referralCode ?? '');
  }

  void _setReferralCode(String input) {
    // Keep the code's stored casing to preserve existing referral URLs.
    final code = input.trim().toUpperCase();
    // Never create a QR for an invented or missing referral code.
    final valid = code.isNotEmpty && code != 'NULL';
    referralCode ??= ''.obs;
    referralLink ??= ''.obs;
    referralCode!.value = valid ? code : '';
    referralLink!.value =
        valid
            ? '${AppBranding.appBaseUrl}/register?ref_code=${Uri.encodeQueryComponent(code)}'
            : '';
  }

  void _updateCardIdentity({Map<String, dynamic>? userData}) {
    final user = UserGlobal.instance;
    final name = [
          userData?['fullName']?.toString(),
          userData?['username']?.toString(),
          user.fullName,
          user.username,
          FirebaseAuth.instance.currentUser?.displayName,
        ]
        .whereType<String>()
        .map((value) => value.trim())
        .firstWhere(
          (value) => value.isNotEmpty && value.toLowerCase() != 'null',
          orElse: () => '${AppBranding.name} User',
        );

    // The Firestore users document takes precedence over a cached shopId.
    final shopId =
        userData != null && userData.containsKey('shopId')
            ? (userData['shopId'] ?? '').toString().trim()
            : (user.shopId ?? '').trim();
    referralHasShop.value = validDocumentId(shopId);
    if (!validDocumentId(shopId)) {
      _activeCardShopId = '';
      referralHasShop.value = false;
      referralCardName.value = name;
      return;
    }

    if (_activeCardShopId != shopId) {
      _activeCardShopId = shopId;
      referralHasShop.value = false;
      referralCardName.value = name;
      unawaited(_loadCardShopName(shopId));
    } else if (!referralHasShop.value) {
      referralCardName.value = name;
    }
  }

  Future<void> _loadCardShopName(String shopId) async {
    try {
      final doc =
          await FirebaseFirestore.instance
              .collection('shops')
              .doc(shopId)
              .get();
      if (isClosed || _activeCardShopId != shopId) return;
      final data = doc.data();
      final actualName = (data?['shopName'] ?? '').toString().trim();
      final ownerId = (data?['ownerId'] ?? '').toString().trim();
      // Check that the referenced shop actually exists and belongs to this
      // account when the shop document contains an owner ID.
      if (doc.exists &&
          actualName.isNotEmpty &&
          (ownerId.isEmpty || ownerId == currentUserUid)) {
        referralHasShop.value = true;
        referralCardName.value = actualName;
      }
    } catch (error) {
      debugPrint('Unable to load referral card shop name: $error');
    }
  }

  void _setupFirebaseListeners() {
    // Wallet
    _wallet = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserUid)
        .snapshots()
        .listen((snapshot) {
          if (isClosed) return;
          if (snapshot.exists) {
            final data = snapshot.data()!;
            _updateCardIdentity(userData: data);
            // Refresh from the actual user document when it arrives.
            if (data['referralCode'] is String) {
              _setReferralCode(data['referralCode'] as String);
            }
            walletBalance.value = (data['walletBalance'] ?? 0.0).toDouble();
            totalEarnings.value = (data['totalEarnings'] ?? 0.0).toDouble();
            totalReferrals.value =
                (data['directReferralsCount'] ?? 0) +
                (data['indirectReferralsCount'] ?? 0);
          }
        }, onError: (Object error) {
          if (!isClosed) historyError.value = true;
        });

    _startHistory();
  }

  final historyBusy = true.obs, historyError = false.obs, hasOlder = false.obs;
  HistoryWindow<QueryDocumentSnapshot<Map<String, dynamic>>>? _earnings,
      _redeems;
  StreamSubscription? _wallet;
  void _startHistory() {
    historyError.value = false;
    historyBusy.value = true;
    HistoryWindow<QueryDocumentSnapshot<Map<String, dynamic>>> make(
      String table,
      String field,
      String date,
    ) {
      final base = FirebaseFirestore.instance
          .collection(table)
          .where(field, isEqualTo: currentUserUid)
          .orderBy(date, descending: true);
      return HistoryWindow<QueryDocumentSnapshot<Map<String, dynamic>>>(
        (after, n) => (after == null ? base : base.startAfterDocument(after))
            .limit(n)
            .snapshots(includeMetadataChanges: true)
            .map(
              (s) => (
                rows: s.docs,
                confirmed:
                    !s.metadata.isFromCache && !s.metadata.hasPendingWrites,
              ),
            ),
        (doc) => (doc.id, doc.data()[date]),
        _syncHistory,
        () {
          if (!isClosed) historyError.value = true;
        },
      );
    }

    _earnings = make('referralEarnings', 'referrerUid', 'createdAt');
    _redeems = make('redeemRequests', 'userUid', 'requestedAt');
    _earnings!.request(visibleItemsCount.value);
    _redeems!.request(visibleItemsCount.value);
  }

  void _syncHistory() {
    if (isClosed) return;
    final a = _earnings!, b = _redeems!;
    try {
      referralHistory.assignAll(
        a.rows.map((doc) => ReferralEarning.fromFirestore(doc)),
      );
      filteredReferralHistory.assignAll(referralHistory);
      redeemHistory.assignAll(
        b.rows.map((doc) => RedeemRequestModel.fromFirestore(doc)),
      );
      _mergeHistory();
      historyBusy.value = a.busy || b.busy;
      hasOlder.value =
          a.more || b.more || combinedHistory.length > visibleItemsCount.value;
    } catch (_) {
      historyError.value = true;
    }
  }

  void nextHistory() {
    if (isClosed || !validDocumentId(currentUserUid)) return;
    if (historyError.value) {
      _earnings?.close();
      _redeems?.close();
      _startHistory();
      return;
    }
    if (historyBusy.value) return;
    visibleItemsCount.value += 10;
    _earnings!.request(visibleItemsCount.value);
    _redeems!.request(visibleItemsCount.value);
    _syncHistory();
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
    _wallet?.cancel();
    _earnings?.close();
    _redeems?.close();
    _debounce?.cancel();
    super.onClose();
  }
}
