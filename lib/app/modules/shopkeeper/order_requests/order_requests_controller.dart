import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../../data/models/order_request_model.dart';

/*class OrderRequestsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final selectedStatus = 'all'.obs;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  Stream<List<OrderRequestModel>> get orders {
    final ownerId = uid;
    if (ownerId == null) return Stream.value(const []);
    return _db
        .collection('orderRequests')
        .where('shopOwnerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map(OrderRequestModel.fromDoc)
            .where((item) => selectedStatus.value == 'all' || item.status == selectedStatus.value)
            .toList());
  }

  Future<void> updateStatus(OrderRequestModel order, String status, {String? message}) async {
    final ownerId = uid;
    if (ownerId == null || order.shopOwnerId != ownerId) {
      throw StateError('You cannot update this order.');
    }
    if (!_allowedNext(order.status).contains(status)) {
      throw StateError('Invalid order status transition.');
    }
    final batch = _db.batch();
    final orderRef = _db.collection('orderRequests').doc(order.orderId);
    batch.update(orderRef, {
      'status': status,
      'shopMessage': message?.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      'statusHistory': FieldValue.arrayUnion([{
        'status': status,
        'by': ownerId,
        'at': Timestamp.now(),
      }]),
    });
    final notificationRef = _db.collection('users').doc(order.userUid)
        .collection('notifications').doc('order_${order.orderId}_$status');
    batch.set(notificationRef, {
      'userUid': order.userUid,
      'type': 'order_update',
      'title': 'Order ${label(status).toLowerCase()}',
      'message': message?.trim().isNotEmpty == true
          ? message!.trim()
          : '${order.productName} is now ${label(status).toLowerCase()}.',
      'orderId': order.orderId,
      'productId': order.productId,
      'shopId': order.shopId,
      'status': status,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  static List<String> _allowedNext(String status) {
    switch (status) {
      case 'confirmed': return const ['preparing', 'cancelled'];
      case 'preparing': return const ['ready', 'cancelled'];
      case 'ready': return const ['out_for_delivery', 'completed'];
      case 'out_for_delivery': return const ['completed'];
      default: return const [];
    }
  }

  static List<String> nextStatuses(String status) => _allowedNext(status);

  static String label(String status) {
    switch (status) {
      case 'confirmed': return 'Confirmed';
      case 'preparing': return 'Preparing';
      case 'ready': return 'Ready';
      case 'out_for_delivery': return 'Out for delivery';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default: return status.replaceAll('_', ' ').capitalizeFirst ?? status;
    }
  }
}*/

class OrderRequestsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final selectedStatus = 'all'.obs;

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  /*Stream<List<OrderRequestModel>> get orders {
    final ownerId = uid;

    if (ownerId == null) {
      return Stream.value(const <OrderRequestModel>[]);
    }

    return _db
        .collection('orderRequests')
        .where('shopOwnerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(OrderRequestModel.fromDoc)
          .toList(),
    );
  }*/
  Stream<List<OrderRequestModel>> get orders {
    final ownerId = uid;

    if (ownerId == null) {
      return Stream.value(const <OrderRequestModel>[]);
    }

    return _db
        .collection('orderRequests')
        .where('shopOwnerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map(OrderRequestModel.fromDoc)
          .toList(),
    );
  }

  Future<void> updateStatus(
      OrderRequestModel order,
      String status, {
        String? message,
      }) async {
    final ownerId = uid;

    if (ownerId == null || order.shopOwnerId != ownerId) {
      throw StateError('You cannot update this order.');
    }

    if (!_allowedNext(order.status).contains(status)) {
      throw StateError('Invalid order status transition.');
    }

    final batch = _db.batch();

    final orderRef = _db
        .collection('orderRequests')
        .doc(order.orderId);

    batch.update(orderRef, {
      'status': status,
      'shopMessage': message?.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      'statusHistory': FieldValue.arrayUnion([
        {
          'status': status,
          'by': ownerId,
          'at': Timestamp.now(),
        }
      ]),
    });

    final notificationRef = _db
        .collection('users')
        .doc(order.userUid)
        .collection('notifications')
        .doc('order_${order.orderId}_$status');

    batch.set(
      notificationRef,
      {
        'userUid': order.userUid,
        'type': 'order_update',
        'title': 'Order ${label(status).toLowerCase()}',
        'message': message?.trim().isNotEmpty == true
            ? message!.trim()
            : '${order.productName} is now ${label(status).toLowerCase()}.',
        'orderId': order.orderId,
        'productId': order.productId,
        'shopId': order.shopId,
        'status': status,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  static List<String> _allowedNext(String status) {
    switch (status) {
      case 'confirmed':
        return const ['preparing', 'cancelled'];

      case 'preparing':
        return const ['ready', 'cancelled'];

      case 'ready':
        return const ['out_for_delivery', 'completed'];

      case 'out_for_delivery':
        return const ['completed'];

      default:
        return const [];
    }
  }

  static List<String> nextStatuses(String status) {
    return _allowedNext(status);
  }

  static String label(String status) {
    switch (status) {
      case 'confirmed':
        return 'Confirmed';

      case 'preparing':
        return 'Preparing';

      case 'ready':
        return 'Ready';

      case 'out_for_delivery':
        return 'Out for delivery';

      case 'completed':
        return 'Completed';

      case 'cancelled':
        return 'Cancelled';

      default:
        return status.replaceAll('_', ' ').capitalizeFirst ?? status;
    }
  }
}
