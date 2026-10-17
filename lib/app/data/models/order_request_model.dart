import 'package:cloud_firestore/cloud_firestore.dart';

class OrderRequestModel {
  const OrderRequestModel({
    required this.orderId,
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
    this.customerMessage,
    this.shopMessage,
    this.createdAt,
    this.updatedAt,
  });

  final String orderId;
  final String enquiryId;
  final String userUid;
  final String shopId;
  final String shopOwnerId;
  final String productId;
  final String productName;
  final String? productImage;
  final int quantity;
  final String fulfilmentMethod;
  final String status;
  final String? customerMessage;
  final String? shopMessage;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory OrderRequestModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    DateTime? asDate(dynamic value) => value is Timestamp ? value.toDate() : null;
    return OrderRequestModel(
      orderId: (data['orderId'] ?? doc.id).toString(),
      enquiryId: (data['enquiryId'] ?? '').toString(),
      userUid: (data['userUid'] ?? '').toString(),
      shopId: (data['shopId'] ?? '').toString(),
      shopOwnerId: (data['shopOwnerId'] ?? '').toString(),
      productId: (data['productId'] ?? '').toString(),
      productName: (data['productName'] ?? 'Product').toString(),
      productImage: data['productImage']?.toString(),
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      fulfilmentMethod: (data['fulfilmentMethod'] ?? 'contact_shop').toString(),
      status: (data['status'] ?? 'confirmed').toString(),
      customerMessage: data['customerMessage']?.toString(),
      shopMessage: data['shopMessage']?.toString(),
      createdAt: asDate(data['createdAt']),
      updatedAt: asDate(data['updatedAt']),
    );
  }
}
