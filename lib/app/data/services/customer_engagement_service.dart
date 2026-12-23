import 'package:shopfinder/app/utils/document_id.dart';
import 'wishlist_cache.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/product_model.dart';
import '../models/shop_model.dart';
import 'customer_personalization_service.dart';
import 'package:flutter/foundation.dart';

class CustomerEngagementService {
  CustomerEngagementService._();
  static final CustomerEngagementService instance = CustomerEngagementService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>>? _userCollection(String name) {
    final uid = _uid;
    if (uid == null || !validDocumentId(uid)) return null;
    return _db.collection('users').doc(uid).collection(name);
  }

  // Lazy singleton, shared by both card types for the application lifetime.
  late final WishlistCache _hearts = _createHearts();

  WishlistCache _createHearts() {
    final cache = WishlistCache((uid, ids) async {
      final rows = await _db.collection('users').doc(uid).collection('wishlist')
          .where(FieldPath.documentId, whereIn: ids).get();
      return rows.docs.map((doc) => doc.id).toSet();
    });
    cache.account(_uid);
    FirebaseAuth.instance.authStateChanges().listen((_) => cache.account(_uid));
    return cache;
  }

  Stream<Heart> heart(String id) {
    _hearts.account(_uid);
    return _hearts.watch(id.trim());
  }

  Stream<List<String>> savedProducts(String uid) {
    if (!validDocumentId(uid) || uid != _uid) return Stream.value(<String>[]);
    _hearts.account(_uid);
    return _db.collection('users').doc(uid).collection('wishlist')
        .orderBy('addedAt', descending: true).limit(101).snapshots().map((snap) {
      if (_uid != uid) return <String>[];
      for (final change in snap.docChanges) {
        if (change.type == DocumentChangeType.removed && snap.docs.length == 101) continue;
        _hearts.remember(uid, change.doc.id, change.type != DocumentChangeType.removed);
      }
      return snap.docs.take(100).map((d) => d.id).toList();
    });
  }

  Stream<Set<String>> savedShopIds() {
    final ref = _userCollection('savedShops');
    if (ref == null) return Stream.value(<String>{});
    return ref.snapshots().map((s) => s.docs.map((d) => d.id).toSet());
  }

  Stream<Set<String>> followedShopIds() {
    final ref = _userCollection('followedShops');
    if (ref == null) return Stream.value(<String>{});
    return ref.snapshots().map((s) => s.docs.map((d) => d.id).toSet());
  }

  Stream<bool> watchFollowingShop(String id) {
    final ref = _userCollection('followedShops');
    if (ref == null) return Stream.value(false);
    return ref.doc(id).snapshots().map((doc) => doc.exists).distinct();
  }

  Future<bool> isFollowingShop(String shopId) async {
    final ref = _userCollection('followedShops');
    if (ref == null || !validDocumentId(shopId)) return false;
    return (await ref.doc(shopId).get()).exists;
  }

  /// Toggles [product] in the signed-in user's wishlist and returns the
  /// authoritative state after the write (`true` = wishlisted).
  ///
  /// Returning the state lets product cards update optimistically while still
  /// reconciling with Firestore if another widget/device changed the same item.
  Future<bool> toggleWishlist(ProductModel product) async {
    final ref = _userCollection('wishlist');
    if (ref == null) throw StateError('Please sign in to use wishlist.');

    final productId = product.productId.trim();
    if (!validDocumentId(productId)) {
      throw StateError('This product cannot be wishlisted because its ID is missing.');
    }

    final uid = _uid!;
    _hearts.account(uid);
    final nextState = await _hearts.toggle(uid, productId, () async {
      final doc = ref.doc(productId);
      final exists = (await doc.get()).exists;
      if (_uid != uid) throw StateError('Account changed.');
      final nextState = !exists;
      final batch = _db.batch();
  
      if (exists) {
        batch.delete(doc);
      } else {
        batch.set(doc, {
          'productId': productId,
          'shopId': product.shopId,
          'productName': product.productName,
          'mainImage': product.mainImage,
          'addedAt': FieldValue.serverTimestamp(),
        });
      }
  
      // The wishlist write is the user-facing action. Analytics/personalization
      // are best-effort and must never make a successful wishlist write look
      // like a failure in the UI.
      await batch.commit();
      return nextState;
    });
    if (_uid != uid) return nextState;
    await _syncMetric(productId, 'wishlistCount');
    if (nextState && _uid == uid) {
      try {
        await CustomerPersonalizationService.instance
            .recordProductSignal(product, event: 'wishlist');
      } catch (_) {
        // Keep the wishlist action successful if personalization is delayed.
      }
    }

    return nextState;
  }

  Future<void> recordProductView(ProductModel product) async {
    if (!validDocumentId(product.productId)) return;
    final ref = _userCollection('recentViews');
    final batch = _db.batch();
    // Product view count is server-owned.
    if (ref != null) {
      batch.set(ref.doc(product.productId), {
        'productId': product.productId,
        'shopId': product.shopId,
        'productName': product.productName,
        'mainImage': product.mainImage,
        'viewedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
    await _syncMetric(product.productId, 'viewCount');
    await CustomerPersonalizationService.instance.recordProductSignal(product, event: 'view');
  }

  Future<void> toggleSavedShop(ShopModel shop) async {
    final ref = _userCollection('savedShops');
    if (ref == null) throw StateError('Please sign in to save shops.');
    final doc = ref.doc(requireDocumentId(shop.shopId));
    if ((await doc.get()).exists) {
      await doc.delete();
    } else {
      await doc.set({
        'shopId': shop.shopId,
        'shopName': shop.shopName,
        'shopLogo': shop.shopLogo,
        'savedAt': FieldValue.serverTimestamp(),
      });
    }
  }


  /// Follow is intentionally separate from savedShops/bookmarks.
  /// A followed shop may send package-limited notifications to this user.
  Future<void> followShop(String shopId, {String source = 'manual'}) async {
    final uid = _uid;
    if (uid == null) throw StateError('Please sign in to follow shops.');
    if (!validDocumentId(shopId)) throw ArgumentError('Shop ID is required.');

    final shopRef = _db.collection('shops').doc(shopId);
    final shopSnap = await shopRef.get();
    if (!shopSnap.exists) throw StateError('Shop not found.');
    final shopData = shopSnap.data() ?? const <String, dynamic>{};
    final ownerId = shopData['ownerId']?.toString();
    if (ownerId == uid) return; // Never follow your own shop.

    final userFollowRef = _db
        .collection('users')
        .doc(uid)
        .collection('followedShops')
        .doc(shopId);
    final shopFollowerRef = shopRef.collection('followers').doc(uid);

    final data = <String, dynamic>{
      'shopId': shopId,
      'shopName': shopData['shopName'],
      'shopLogo': shopData['shopLogo'],
      'followedAt': FieldValue.serverTimestamp(),
      'source': source,
      'notificationsEnabled': true,
    };

    final follower = <String, dynamic>{
      'userId': uid,
      'followedAt': FieldValue.serverTimestamp(),
      'source': source,
      'notificationsEnabled': true,
    };
    if (source == 'qr') {
      await _db.runTransaction<void>((transaction) async {
        if ((await transaction.get(userFollowRef)).exists) return;
        transaction.set(userFollowRef, data);
        transaction.set(shopFollowerRef, follower, SetOptions(merge: true));
      });
      return;
    }
    final batch = _db.batch();
    batch.set(userFollowRef, data, SetOptions(merge: true));
    batch.set(shopFollowerRef, follower, SetOptions(merge: true));
    await batch.commit();
  }

  Future<void> unfollowShop(String shopId) async {
    requireDocumentId(shopId);
    final uid = _uid;
    if (uid == null) throw StateError('Please sign in to manage followed shops.');

    final batch = _db.batch();
    batch.delete(_db
        .collection('users')
        .doc(uid)
        .collection('followedShops')
        .doc(shopId));
    batch.delete(_db
        .collection('shops')
        .doc(shopId)
        .collection('followers')
        .doc(uid));
    await batch.commit();
  }

  Future<List<String>> loadOrderedIds(String collection, String orderField) async {
    final ref = _userCollection(collection);
    if (ref == null) return const [];
    final snap = await ref.orderBy(orderField, descending: true).limit(100).get();
    return snap.docs.map((d) => d.id).toList();
  }
  Future<String> createProductEnquiry({
    required ProductModel product,
    required ShopModel shop,
    required String fulfilmentMethod,
    String? message,
    int quantity = 1,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Please sign in to contact the shop.');
    final ref = _db.collection('productEnquiries').doc();
    await ref.set({
      'enquiryId': ref.id,
      'userUid': uid,
      'shopId': shop.shopId,
      'shopOwnerId': shop.ownerId,
      'productId': product.productId,
      'productName': product.productName,
      'productImage': product.mainImage,
      'quantity': quantity < 1 ? 1 : quantity,
      'fulfilmentMethod': fulfilmentMethod,
      'message': message?.trim(),
      'status': 'new',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _syncMetric(product.productId, 'enquiryCount', sourceId: ref.id);
   // await CustomerPersonalizationService.instance.recordProductSignal(product, event: 'enquiry');
    try {
      await CustomerPersonalizationService.instance.recordProductSignal(
        product,
        event: 'enquiry',
      );
    } catch (e) {
      debugPrint('Enquiry personalization error: $e');
    }
    return ref.id;
  }

  Future<void> _syncMetric(
    String productId,
    String metric, {
    String? sourceId,
  }) async {
    try {
      await _functions.httpsCallable('updateProductEngagement').call({
        'productId': productId,
        'metric': metric,
        if (sourceId != null) 'sourceId': sourceId,
      });
    } catch (_) {
      // The user action itself remains successful even if analytics is delayed.
      // The callable is idempotent, so a later legitimate sync can safely retry.
    }
  }

}
