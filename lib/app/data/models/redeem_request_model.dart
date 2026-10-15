import 'package:cloud_firestore/cloud_firestore.dart';

class RedeemRequestModel {
  final String id;
  final String redeemId;
  final String userUid;
  final double amount;
  final DateTime requestedAt;
  final String status;
  final DateTime? processedAt;
  final String? processedBy;
  final String? transactionId;
  final String? utr;

  // Payment Details
  final String paymentMethod;
  final String? upiId;
  final String? accountNumber;
  final String? ifscCode;
  final String? accountHolderName;
  final String? branchName;
  final String? remarks;

  RedeemRequestModel({
    required this.id,
    required this.redeemId,
    required this.userUid,
    required this.amount,
    required this.requestedAt,
    required this.status,
    required this.paymentMethod,
    this.upiId,
    this.accountNumber,
    this.ifscCode,
    this.accountHolderName,
    this.branchName,
    this.processedAt,
    this.processedBy,
    this.transactionId,
    this.utr,
    this.remarks,
  });

  factory RedeemRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RedeemRequestModel(
      id: doc.id,
      redeemId: data['redeemId'] ?? '',
      userUid: data['userUid'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      requestedAt:
          data['requestedAt'] != null
              ? (data['requestedAt'] as Timestamp).toDate()
              : DateTime.now(),
      status: data['status'] ?? 'pending',
      paymentMethod: data['paymentMethod'] ?? 'upi',
      upiId: data['upiIdMasked'] ?? data['upiId'],
      accountNumber: data['accountNumberMasked'] ?? data['accountNumber'],
      ifscCode: data['ifscCode'],
      accountHolderName: data['accountHolderName'],
      branchName: data['branchName'],
      processedAt:
          data['processedAt'] != null
              ? (data['processedAt'] as Timestamp).toDate()
              : null,
      processedBy: data['processedBy'],
      transactionId: data['transactionId'] ?? data['bulkpeTransactionId'],
      utr: data['utr'] ?? data['bulkpeUtr'],
      remarks: data['remarks'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'redeemId': redeemId,
      'userUid': userUid,
      'amount': amount,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'status': status,
      'paymentMethod': paymentMethod,
      'upiId': upiId,
      'accountNumber': accountNumber,
      'ifscCode': ifscCode,
      'accountHolderName': accountHolderName,
      'branchName': branchName,
      'processedAt':
          processedAt != null ? Timestamp.fromDate(processedAt!) : null,
      'processedBy': processedBy,
      'transactionId': transactionId,
      'utr': utr,
      'remarks': remarks,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
