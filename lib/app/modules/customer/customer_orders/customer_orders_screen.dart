import 'order_pages.dart';
import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../data/models/order_request_model.dart';

class CustomerOrdersScreen extends StatelessWidget {
  const CustomerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = FirebaseAuth.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: StreamBuilder<User?>(
        stream: auth.authStateChanges(),
        initialData: auth.currentUser,
        builder: (_, session) {
          final uid = session.data?.uid;
          if (uid == null)
            return const Center(child: Text('Sign in to view your orders.'));
          final base = FirebaseFirestore.instance
              .collection('orderRequests')
              .where('userUid', isEqualTo: uid)
              .orderBy('createdAt', descending: true);
          return OrderPages<QueryDocumentSnapshot<Map<String, dynamic>>>(
            key: ValueKey(uid),
            identity: (doc) => doc.id,
            boundary: (doc) => (doc.id, doc.data()['createdAt']),
            watch: (after, limit) {
              final query =
                  after == null ? base : base.startAfterDocument(after);
              return query
                  .limit(limit)
                  .snapshots(includeMetadataChanges: true)
                  .map(
                    (s) => (
                      rows: s.docs,
                      confirmed:
                          !s.metadata.isFromCache &&
                          !s.metadata.hasPendingWrites,
                    ),
                  );
            },
            card:
                (doc) => _CustomerOrderCard(
                  order: OrderRequestModel.fromDoc(doc),
                  uid: uid,
                ),
          );
        },
      ),
    );
  }
}

class _CustomerOrderCard extends StatelessWidget {
  const _CustomerOrderCard({required this.order, required this.uid});
  final OrderRequestModel order;
  final String uid;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: order.productImage ?? '',
                  width: 58,
                  height: 58,
                  fit: BoxFit.cover,
                  errorWidget:
                      (_, __, ___) => const SizedBox(
                        width: 58,
                        height: 58,
                        child: Icon(Icons.image_outlined),
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.productName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Qty ${order.quantity} • ${order.fulfilmentMethod.replaceAll('_', ' ')}',
                    ),
                    Text(
                      _label(order.status),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _color(order.status),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: _progress(order.status)),
          if (order.shopMessage?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(order.shopMessage!),
          ],
          if (order.status == 'confirmed') ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _cancel(context),
              icon: const Icon(Icons.close),
              label: const Text('Cancel request'),
            ),
          ],
        ],
      ),
    ),
  );

  Future<void> _cancel(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Cancel order request?'),
            content: const Text(
              'Cancellation is allowed only before the shop starts preparing the order.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep order'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Cancel request'),
              ),
            ],
          ),
    );
    if (yes != true) return;
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final ref = FirebaseFirestore.instance
          .collection('orderRequests')
          .doc(order.orderId);
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null ||
          data['userUid'] != uid ||
          data['status'] != 'confirmed') {
        throw StateError('This order can no longer be cancelled.');
      }
      tx.update(ref, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': FieldValue.arrayUnion([
          {'status': 'cancelled', 'by': uid, 'at': Timestamp.now()},
        ]),
      });
    });
  }

  static String _label(String s) => s
      .replaceAll('_', ' ')
      .split(' ')
      .map((e) => e.isEmpty ? e : '${e[0].toUpperCase()}${e.substring(1)}')
      .join(' ');
  static double _progress(String s) {
    switch (s) {
      case 'confirmed':
        return .2;
      case 'preparing':
        return .45;
      case 'ready':
        return .7;
      case 'out_for_delivery':
        return .85;
      case 'completed':
        return 1;
      default:
        return 0;
    }
  }

  static Color _color(String s) {
    if (s == 'completed') return Colors.green;
    if (s == 'cancelled') return Colors.red;
    return Colors.indigo;
  }
}
