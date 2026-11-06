import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../../data/models/product_enquiry_model.dart';

class ProductEnquiriesController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final selectedStatus = 'all'.obs;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

 /* Stream<List<ProductEnquiryModel>> get enquiries {
    final ownerId = uid;
    if (ownerId == null) return Stream.value(const []);
    return _db
        .collection('productEnquiries')
        .where('shopOwnerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map(ProductEnquiryModel.fromDoc)
            .where((item) => selectedStatus.value == 'all' || item.status == selectedStatus.value)
            .toList());
  }*/
 /* Stream<List<ProductEnquiryModel>> get enquiries {
    final ownerId = uid;

    if (ownerId == null) {
      return Stream.value(const <ProductEnquiryModel>[]);
    }

    return _db
        .collection('productEnquiries')
        .where('shopOwnerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(ProductEnquiryModel.fromDoc)
          .toList(),
    );
  }*/
  Stream<List<ProductEnquiryModel>> get enquiries {
    final ownerId = uid;

    if (ownerId == null) {
      return Stream.value(const <ProductEnquiryModel>[]);
    }

    return _db
        .collection('productEnquiries')
        .where('shopOwnerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(ProductEnquiryModel.fromDoc)
          .toList(),
    );
  }

  Future<void> updateStatus(
    ProductEnquiryModel enquiry,
    String status, {
    String? reply,
  }) async {
    final ownerId = uid;
    if (ownerId == null || enquiry.shopOwnerId != ownerId) {
      throw StateError('You cannot update this enquiry.');
    }
    final enquiryRef = _db.collection('productEnquiries').doc(enquiry.enquiryId);
    final notificationRef = _db
        .collection('users')
        .doc(enquiry.userUid)
        .collection('notifications')
        .doc('product_enquiry_${enquiry.enquiryId}_$status');
    final batch = _db.batch();
    final enquiryUpdate = <String, dynamic>{
      'status': status,
      'shopReply': reply?.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      'respondedBy': ownerId,
    };
    // Keep the first response timestamp stable for accurate response-time analytics.
    if (enquiry.respondedAt == null) {
      enquiryUpdate['respondedAt'] = FieldValue.serverTimestamp();
    }
    batch.update(enquiryRef, enquiryUpdate);
    if (status == 'accepted') {
      final orderRef = _db.collection('orderRequests').doc(enquiry.enquiryId);
      batch.set(orderRef, {
        'orderId': enquiry.enquiryId,
        'enquiryId': enquiry.enquiryId,
        'userUid': enquiry.userUid,
        'shopId': enquiry.shopId,
        'shopOwnerId': enquiry.shopOwnerId,
        'productId': enquiry.productId,
        'productName': enquiry.productName,
        'productImage': enquiry.productImage,
        'quantity': enquiry.quantity,
        'fulfilmentMethod': enquiry.fulfilmentMethod,
        'customerMessage': enquiry.message,
        'shopMessage': reply?.trim(),
        'status': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': [
          {'status': 'confirmed', 'by': ownerId, 'at': Timestamp.now()}
        ],
      }, SetOptions(merge: true));
    }
    batch.set(notificationRef, {
      'userUid': enquiry.userUid,
      'type': 'product_enquiry_update',
      'title': _titleFor(status),
      'message': reply?.trim().isNotEmpty == true
          ? reply!.trim()
          : 'Your enquiry for ${enquiry.productName} is now ${_label(status).toLowerCase()}.',
      'enquiryId': enquiry.enquiryId,
      'productId': enquiry.productId,
      'shopId': enquiry.shopId,
      'status': status,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  String _titleFor(String status) {
    switch (status) {
      case 'accepted': return 'Product request accepted';
      case 'unavailable': return 'Product currently unavailable';
      case 'completed': return 'Product enquiry completed';
      case 'cancelled': return 'Product enquiry cancelled';
      default: return 'Product enquiry updated';
    }
  }

  static String label(String status) => _label(status);
  static String _label(String status) {
    switch (status) {
      case 'new': return 'New';
      case 'contacted': return 'Contacted';
      case 'accepted': return 'Accepted';
      case 'unavailable': return 'Unavailable';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default: return status.replaceAll('_', ' ').capitalizeFirst ?? status;
    }
  }
}
