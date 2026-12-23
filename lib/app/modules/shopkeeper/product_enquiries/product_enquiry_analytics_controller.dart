import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../../data/models/product_enquiry_model.dart';

class ProductEnquiryAnalyticsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final selectedRangeDays = 30.obs;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  Stream<List<ProductEnquiryModel>> get enquiries {
    final ownerId = uid;
    if (ownerId == null) return Stream.value(const []);
    final days = selectedRangeDays.value;
    final base = _db
        .collection('productEnquiries')
        .where('shopOwnerId', isEqualTo: ownerId);
    final query = days <= 0 ? base : base.where('createdAt',
        isGreaterThan: Timestamp.fromDate(DateTime.now().subtract(Duration(days: days))));
    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(ProductEnquiryModel.fromDoc).toList());
  }

  List<ProductEnquiryModel> applyRange(List<ProductEnquiryModel> source) {
    final days = selectedRangeDays.value;
    if (days <= 0) return source;
    final threshold = DateTime.now().subtract(Duration(days: days));
    return source.where((item) => item.createdAt?.isAfter(threshold) ?? false).toList();
  }

  EnquiryAnalytics buildAnalytics(List<ProductEnquiryModel> source) {
    final items = applyRange(source);
    final statusCounts = <String, int>{};
    final fulfilmentCounts = <String, int>{};
    final productCounts = <String, int>{};
    final responseMinutes = <double>[];

    for (final item in items) {
      statusCounts[item.status] = (statusCounts[item.status] ?? 0) + 1;
      fulfilmentCounts[item.fulfilmentMethod] =
          (fulfilmentCounts[item.fulfilmentMethod] ?? 0) + 1;
      productCounts[item.productName] = (productCounts[item.productName] ?? 0) + 1;
      final respondedAt = item.respondedAt;
      final createdAt = item.createdAt;
      if (respondedAt != null && createdAt != null && !respondedAt.isBefore(createdAt)) {
        responseMinutes.add(respondedAt.difference(createdAt).inSeconds / 60);
      }
    }

    final responded = items.where((e) => e.status != 'new').length;
    final accepted = items.where((e) => const ['accepted', 'completed'].contains(e.status)).length;
    final completed = items.where((e) => e.status == 'completed').length;
    final unavailable = items.where((e) => e.status == 'unavailable').length;
    final averageResponseMinutes = responseMinutes.isEmpty
        ? null
        : responseMinutes.reduce((a, b) => a + b) / responseMinutes.length;

    final topProducts = productCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return EnquiryAnalytics(
      total: items.length,
      newCount: statusCounts['new'] ?? 0,
      responded: responded,
      accepted: accepted,
      completed: completed,
      unavailable: unavailable,
      averageResponseMinutes: averageResponseMinutes,
      statusCounts: statusCounts,
      fulfilmentCounts: fulfilmentCounts,
      topProducts: topProducts.take(5).toList(),
    );
  }
}

class EnquiryAnalytics {
  const EnquiryAnalytics({
    required this.total,
    required this.newCount,
    required this.responded,
    required this.accepted,
    required this.completed,
    required this.unavailable,
    required this.averageResponseMinutes,
    required this.statusCounts,
    required this.fulfilmentCounts,
    required this.topProducts,
  });

  final int total;
  final int newCount;
  final int responded;
  final int accepted;
  final int completed;
  final int unavailable;
  final double? averageResponseMinutes;
  final Map<String, int> statusCounts;
  final Map<String, int> fulfilmentCounts;
  final List<MapEntry<String, int>> topProducts;

  double get responseRate => total == 0 ? 0 : responded / total;
  double get acceptanceRate => total == 0 ? 0 : accepted / total;
  double get completionRate => total == 0 ? 0 : completed / total;
}
