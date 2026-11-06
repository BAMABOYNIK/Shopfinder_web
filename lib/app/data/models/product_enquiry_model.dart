import 'package:cloud_firestore/cloud_firestore.dart';

class ProductEnquiryModel {
  const ProductEnquiryModel({
    required this.enquiryId,
    required this.userUid,
    required this.shopId,
    required this.shopOwnerId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.fulfilmentMethod,
    required this.status,
    this.productImage,
    this.message,
    this.shopReply,
    this.createdAt,
    this.updatedAt,
    this.respondedAt,
  });

  final String enquiryId;
  final String userUid;
  final String shopId;
  final String shopOwnerId;
  final String productId;
  final String productName;
  final String? productImage;
  final int quantity;
  final String fulfilmentMethod;
  final String? message;
  final String status;
  final String? shopReply;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? respondedAt;

  factory ProductEnquiryModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    DateTime? date(dynamic value) => value is Timestamp ? value.toDate() : null;
    return ProductEnquiryModel(
      enquiryId: (data['enquiryId'] ?? doc.id).toString(),
      userUid: (data['userUid'] ?? '').toString(),
      shopId: (data['shopId'] ?? '').toString(),
      shopOwnerId: (data['shopOwnerId'] ?? '').toString(),
      productId: (data['productId'] ?? '').toString(),
      productName: (data['productName'] ?? 'Product').toString(),
      productImage: data['productImage']?.toString(),
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      fulfilmentMethod: (data['fulfilmentMethod'] ?? 'contact_shop').toString(),
      message: data['message']?.toString(),
      status: (data['status'] ?? 'new').toString(),
      shopReply: data['shopReply']?.toString(),
      createdAt: date(data['createdAt']),
      updatedAt: date(data['updatedAt']),
      respondedAt: date(data['respondedAt']),
    );
  }
}
