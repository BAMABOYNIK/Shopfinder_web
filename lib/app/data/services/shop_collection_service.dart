import 'package:shopfinder/app/utils/document_id.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/shop_collection_model.dart';

class ShopCollectionService {
  ShopCollectionService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _collectionRef(String shopId) {
    return _db.collection('shops').doc(requireDocumentId(shopId)).collection('productCollections');
  }

  Stream<List<ShopCollectionModel>> watchCollections(String shopId) {
    if (!validDocumentId(shopId)) return Stream.value(<ShopCollectionModel>[]);
    return _collectionRef(shopId)
        .orderBy('sortOrder')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ShopCollectionModel.fromMap(doc.data()))
            .where((item) => item.isActive)
            .toList());
  }

  Future<List<ShopCollectionModel>> getCollections(String shopId) async {
    if (!validDocumentId(shopId)) return <ShopCollectionModel>[];
    final snapshot = await _collectionRef(shopId).orderBy('sortOrder').get();
    return snapshot.docs
        .map((doc) => ShopCollectionModel.fromMap(doc.data()))
        .where((item) => item.isActive)
        .toList();
  }

  /// Creates a collection node. A shop can have at most three levels:
  /// level 1 -> level 2 -> level 3.
  Future<ShopCollectionModel> createCollection({
    required String shopId,
    required String name,
    String? parentCollectionId,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw Exception('Collection name is required.');
    }

    if (parentCollectionId != null && parentCollectionId.isNotEmpty) {
      final parent = await _collectionRef(shopId).doc(requireDocumentId(parentCollectionId)).get();
      if (!parent.exists) {
        throw Exception('Parent collection was not found.');
      }
      final parentData = parent.data() ?? <String, dynamic>{};
      if (parentData['isActive'] == false) {
        throw Exception('Parent collection is no longer active.');
      }

      // Parent at level 3 already has a parent (level 2) whose parent is
      // level 1. In that case a child would become level 4, so reject it.
      final parentParentId =
          parentData['parentCollectionId']?.toString().trim() ?? '';
      if (parentParentId.isNotEmpty) {
        final grandParent =
            await _collectionRef(shopId).doc(requireDocumentId(parentParentId)).get();
        final grandParentParentId = grandParent
                .data()?['parentCollectionId']
                ?.toString()
                .trim() ??
            '';
        if (grandParentParentId.isNotEmpty) {
          throw Exception('Only three collection levels are supported.');
        }
      }
    }

    final duplicateQuery = await (parentCollectionId == null ||
            parentCollectionId.isEmpty
        ? _collectionRef(shopId).where('parentCollectionId', isNull: true)
        : _collectionRef(shopId)
            .where('parentCollectionId', isEqualTo: parentCollectionId))
        .get();

    final duplicate = duplicateQuery.docs.any((doc) {
      final data = doc.data();
      return data['isActive'] != false &&
          (data['name']?.toString().trim().toLowerCase() ?? '') ==
              cleanName.toLowerCase();
    });
    if (duplicate) {
      throw Exception('A collection with this name already exists here.');
    }

    final siblingCount = duplicateQuery.docs
        .where((doc) => doc.data()['isActive'] != false)
        .length;
    final ref = _collectionRef(shopId).doc();
    final model = ShopCollectionModel(
      collectionId: ref.id,
      shopId: shopId,
      name: cleanName,
      parentCollectionId: parentCollectionId,
      sortOrder: siblingCount,
      isActive: true,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    );
    await ref.set(model.toMap());
    return model;
  }

  Future<void> renameCollection({
    required String shopId,
    required String collectionId,
    required String newName,
  }) async {
    final cleanName = newName.trim();
    if (cleanName.isEmpty) throw Exception('Collection name is required.');

    final current = await _collectionRef(shopId).doc(requireDocumentId(collectionId)).get();
    if (!current.exists) throw Exception('Collection was not found.');
    final parentId = current.data()?['parentCollectionId'];

    final siblings = await (parentId == null || parentId.toString().isEmpty
            ? _collectionRef(shopId).where('parentCollectionId', isNull: true)
            : _collectionRef(shopId)
                .where('parentCollectionId', isEqualTo: parentId))
        .get();
    final duplicate = siblings.docs.any((doc) {
      if (doc.id == collectionId) return false;
      final data = doc.data();
      return data['isActive'] != false &&
          (data['name']?.toString().trim().toLowerCase() ?? '') ==
              cleanName.toLowerCase();
    });
    if (duplicate) {
      throw Exception('A collection with this name already exists here.');
    }

    await current.reference.update({
      'name': cleanName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteCollection({
    required String shopId,
    required ShopCollectionModel collection,
  }) async {
    final children = await _collectionRef(shopId)
        .where('parentCollectionId', isEqualTo: collection.collectionId)
        .get();
    if (children.docs.any((doc) => doc.data()['isActive'] != false)) {
      throw Exception('Delete or move its child collections first.');
    }

    // A collection id can be stored in any of the three product path fields.
    // Check all of them so deletion remains safe even for legacy/moved data.
    for (final field in const [
      'collectionId',
      'subCollectionId',
      'thirdCollectionId',
    ]) {
      final products = await _db
          .collection('products')
          .where(field, isEqualTo: collection.collectionId)
          .get();
      final hasActiveProducts = products.docs.any((doc) {
        final data = doc.data();
        return data['isDeleted'] != true && data['is_deleted'] != true;
      });
      if (hasActiveProducts) {
        throw Exception('This collection is still assigned to products.');
      }
    }

    await _collectionRef(shopId).doc(requireDocumentId(collection.collectionId)).update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
