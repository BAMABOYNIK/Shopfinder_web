import 'package:cloud_firestore/cloud_firestore.dart';

class ReferralEarning {
  final String id;
  final int amount;
  final DateTime createdAt;

  final String fromShopId;
  final String fromShopName;
  final String fromUserId;

  final int level;
  final int rechargeNumber;

  final String referrerUid;
  final String referrerName;

  final String status;
  final String type;

  ReferralEarning({
    required this.id,
    required this.amount,
    required this.createdAt,
    required this.fromShopId,
    required this.fromShopName,
    required this.fromUserId,
    required this.level,
    required this.rechargeNumber,
    required this.referrerUid,
    required this.referrerName,
    required this.status,
    required this.type,
  });

  factory ReferralEarning.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReferralEarning(
      id: doc.id,
      amount: (data['amount'] ?? 0) as int,
      createdAt: (data['createdAt'] as Timestamp).toDate(),

      fromShopId: data['fromShopId'] ?? '',
      fromShopName: data['fromShopName'] ?? '',
      fromUserId: data['fromUserId'] ?? '',

      level: data['level'] ?? 1,
      rechargeNumber: data['rechargeNumber'] ?? 0,

      referrerUid: data['referrerUid'] ?? '',
      referrerName: data['referrerName'] ?? '',

      status: data['status'] ?? 'pending',
      type: data['type'] ?? 'Direct Referral',
    );
  }
}

// For tree view
class ReferralNetworkLevel1 {
  final String uid;
  final String name;
  final DateTime joined;
  final List<ReferralNetworkLevel2> level2Users;
  final double earningsFromThisBranch;

  ReferralNetworkLevel1({
    required this.uid,
    required this.name,
    required this.joined,
    required this.level2Users,
    required this.earningsFromThisBranch,
  });
}

class ReferralNetworkLevel2 {
  final String uid;
  final String name;
  final DateTime joined;
  final double earningsFromThis;

  ReferralNetworkLevel2({
    required this.uid,
    required this.name,
    required this.joined,
    required this.earningsFromThis,
  });
}
