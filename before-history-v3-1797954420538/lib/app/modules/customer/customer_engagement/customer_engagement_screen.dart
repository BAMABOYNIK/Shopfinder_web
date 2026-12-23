import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/models/product_enquiry_model.dart';
import '../../../data/models/shop_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../routes/app_routes.dart';
import 'customer_engagement_controller.dart';

class CustomerEngagementScreen extends StatelessWidget {
  const CustomerEngagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // This route already provides CustomerEngagementController via its binding.
    // Reuse that instance so lifecycle/disposal and live wishlist syncing work
    // correctly instead of creating a second controller from the widget tree.
    final c = Get.find<CustomerEngagementController>();
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Saved & Recent'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Wishlist', icon: Icon(Icons.favorite_outline)),
            Tab(text: 'Recent', icon: Icon(Icons.history)),
            Tab(text: 'Shops', icon: Icon(Icons.storefront_outlined)),
            Tab(text: 'Enquiries', icon: Icon(Icons.chat_bubble_outline)),
          ]),
        ),
        body: Obx(() {
          if (c.isLoading.value) return const Center(child: CircularProgressIndicator());
          return TabBarView(children: [
            _products(c.wishlist, empty: 'Your wishlist is empty', onRemove: c.removeWishlist),
            _products(c.recentlyViewed, empty: 'No recently viewed products'),
            _shops(c),
            const _CustomerEnquiriesTab(),
          ]);
        }),
      ),
    );
  }

  Future<void> _openSavedProduct(ProductModel product) async {
    try {
      final active = product.isDeleted != true &&
          await FirestoreService().hasActiveCustomerRecharge(product.shopId);
      if (!active) {
        Get.snackbar(
          'Product unavailable',
          'This shop is not currently recharged. Your saved product is safe.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
      Get.toNamed(
        AppRoutes.customerProductDetailsScreen,
        arguments: product,
        preventDuplicates: false,
      );
    } catch (_) {
      Get.snackbar('Unable to open product',
          'Could not verify the shop recharge status.',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _openSavedShop(ShopModel shop) async {
    try {
      if (!await FirestoreService().hasActiveCustomerRecharge(shop.shopId)) {
        Get.snackbar(
          'Shop unavailable',
          'This shop is not currently recharged. It remains in your saved list.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
      Get.toNamed(
        AppRoutes.customersShopDetails,
        arguments: {'shopId': shop.shopId},
      );
    } catch (_) {
      Get.snackbar('Unable to open shop',
          'Could not verify the shop recharge status.',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Widget _products(List<ProductModel> products, {required String empty, Future<void> Function(ProductModel)? onRemove}) {
    if (products.isEmpty) return Center(child: Text(empty));
    return RefreshIndicator(
      onRefresh: Get.find<CustomerEngagementController>().loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final p = products[i];
          return ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(imageUrl: p.mainImage ?? '', width: 58, height: 58, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.image_outlined)),
            ),
            title: Text(p.productName ?? 'Product', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.description != null)
                  Text(
                    p.description!,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                Text('₹${p.generalAttributes?['sellingPrice'] ?? 0}'),
              ],
            ),
            trailing: onRemove == null ? const Icon(Icons.chevron_right) : IconButton(icon: const Icon(Icons.favorite, color: Colors.red), onPressed: () => onRemove(p)),
            onTap: () => _openSavedProduct(p),
          );
        },
      ),
    );
  }

  Widget _shops(CustomerEngagementController c) {
    final shops = c.shopsForTab;
    if (shops.isEmpty) {
      return const Center(child: Text('No bookmarked or followed shops'));
    }
    return RefreshIndicator(
      onRefresh: c.loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: shops.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final s = shops[i];
          final followed = c.isFollowed(s);
          final saved = c.isSaved(s);
          return ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: CircleAvatar(
              backgroundImage: (s.shopLogo ?? '').isEmpty ? null : NetworkImage(s.shopLogo!),
            ),
            title: Text(s.shopName ?? 'Shop'),
            subtitle: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.address?['area']?.toString() ?? s.address?['city']?.toString() ?? ''),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (followed)
                      const Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(Icons.notifications_active, size: 16),
                        label: Text('Followed'),
                      ),
                    if (saved)
                      const Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(Icons.bookmark, size: 16),
                        label: Text('Bookmarked'),
                      ),
                  ],
                ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'unfollow') await c.unfollowShop(s);
                if (value == 'bookmark') await c.removeSavedShop(s);
              },
              itemBuilder: (_) => [
                if (saved)
                  const PopupMenuItem(
                    value: 'bookmark',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.bookmark_remove_outlined),
                      title: Text('Remove bookmark'),
                    ),
                  ),
                if (followed)
                  const PopupMenuItem(
                    value: 'unfollow',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.notifications_off_outlined),
                      title: Text('Unfollow shop'),
                    ),
                  ),
              ],
            ),
            onTap: () => _openSavedShop(s),
          );
        },
      ),
    );
  }

}


class _CustomerEnquiriesTab extends StatelessWidget {
  const _CustomerEnquiriesTab();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Center(child: Text('Sign in to view your enquiries.'));
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('productEnquiries')
          .where('userUid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Unable to load enquiries: ${snapshot.error}'));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final items = snapshot.data!.docs.map(ProductEnquiryModel.fromDoc).toList();
        if (items.isEmpty) return const Center(child: Text('You have not sent any product enquiries.'));
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final e = items[i];
            return Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: e.productImage ?? '', width: 54, height: 54, fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox(width: 54, height: 54, child: Icon(Icons.image_outlined)),
                  ),
                ),
                title: Text(e.productName, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Qty ${e.quantity} • ${e.fulfilmentMethod.replaceAll('_', ' ')}'),
                  Text(_statusLabel(e.status), style: TextStyle(fontWeight: FontWeight.w700, color: _statusColor(e.status))),
                  if (e.shopReply?.trim().isNotEmpty == true) Text(e.shopReply!, maxLines: 2, overflow: TextOverflow.ellipsis),
                ]),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );
  }

  static String _statusLabel(String status) {
    switch (status) {
      case 'new': return 'Waiting for shop response';
      case 'contacted': return 'Shop contacted you';
      case 'accepted': return 'Request accepted';
      case 'unavailable': return 'Currently unavailable';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default: return status.replaceAll('_', ' ');
    }
  }

  static Color _statusColor(String status) {
    switch (status) {
      case 'accepted': return Colors.green;
      case 'unavailable':
      case 'cancelled': return Colors.red;
      case 'completed': return Colors.blueGrey;
      default: return Colors.orange;
    }
  }
}
