import 'package:shopfinder/app/utils/document_id.dart';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:cloud_functions/cloud_functions.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/shop_model.dart';
import '../models/user_model.dart';
import 'customer_catalog_visibility.dart';



class ProductPage {
  final List<ProductModel> products;
  final DocumentSnapshot<Map<String, dynamic>>? lastDocument;
  final bool hasMore;

  const ProductPage({
    required this.products,
    required this.lastDocument,
    required this.hasMore,
  });
}

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Set<String> _shopkeeperGeneralAttributeKeys = {
    'brand',
    'weight',
    'unit',
    'description',
    'expiryDate',
    'mrp',
    'sellingPrice',
    'inStock',
  };

  Map<String, dynamic> _editableGeneralAttributes(
    Map<String, dynamic>? attributes,
  ) {
    if (attributes == null) return <String, dynamic>{};
    return <String, dynamic>{
      for (final key in _shopkeeperGeneralAttributeKeys)
        if (attributes.containsKey(key)) key: attributes[key],
    };
  }

  Map<String, dynamic> _normalizeProductUpdate(Map<String, dynamic> data) {
    final normalized = Map<String, dynamic>.from(data);
    final general = normalized.remove('generalAttributes');

    // Never replace the whole map: server-owned analytics remain untouched.
    if (general is Map) {
      final generalMap = Map<String, dynamic>.from(general);
      for (final key in _shopkeeperGeneralAttributeKeys) {
        if (generalMap.containsKey(key)) {
          normalized['generalAttributes.$key'] = generalMap[key];
        }
      }
    }

    return normalized;
  }

  // ----------------------------------------------------------------------
  // IDs for public shop/product documents
  // ----------------------------------------------------------------------

  Future<String> generateUniqueShopId(String userId) async {
    const String prefix = "SHOP";
    const int totalLength = 12; // SHOP + 8 characters
    const int codeLength = totalLength - prefix.length;

    String userPart = userId.replaceAll(RegExp(r'[^A-Z0-9]'), '').toUpperCase();
    if (userPart.length > 6) userPart = userPart.substring(0, 6);

    String uniqueCode;
    bool exists;

    do {
      final randomPart = _generateRandomString(codeLength - userPart.length);
      uniqueCode = prefix + userPart + randomPart;

      exists = await _db
          .collection("shops")
          .where("shopId", isEqualTo: uniqueCode)
          .limit(1)
          .get()
          .then((snapshot) => snapshot.docs.isNotEmpty);
    } while (exists);

    return uniqueCode;
  }

  // Helper: Generate random alphanumeric string
  String _generateRandomString(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  Future<String> generateUniqueProductId() async {
    const String prefix = "PROD";
    const int digitsLength = 6;
    const int totalLength = prefix.length + digitsLength;

    String candidate;
    bool exists;

    do {
      // Generate random 6-digit number (100000 to 999999)
      final randomNumber =
          100000 + Random().nextInt(900000); // Ensures 6 digits
      candidate = prefix + randomNumber.toString();

      // Check if this productId already exists
      exists = await _db
          .collection("products")
          .where("productId", isEqualTo: candidate)
          .limit(1)
          .get()
          .then((snapshot) => snapshot.docs.isNotEmpty);
    } while (exists);

    return candidate;
  }

  // ----------------------------------------------------------------------
  // 🔵 USER CRUD
  // ----------------------------------------------------------------------
  Future<UserModel?> getUser(String userId) async {
    if (!validDocumentId(userId)) return null;
    try {
      DocumentSnapshot snapshot =
          await _db.collection("users").doc(requireDocumentId(userId)).get();

      if (!snapshot.exists) return null;

      return UserModel.fromMap({
        ...(snapshot.data() as Map<String, dynamic>),
        'userId': snapshot.id,
      });
    } catch (e) {
      throw Exception("Get user failed: $e");
    }
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      await _db.collection("users").doc(requireDocumentId(userId)).update(data);
    } catch (e) {
      throw Exception("Update user failed: $e");
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      await _db.collection("users").doc(requireDocumentId(userId)).update({"is_deleted": true});
    } catch (e) {
      throw Exception("Delete user failed: $e");
    }
  }

  // ----------------------------------------------------------------------
  // 🔵 CATEGORY CRUD
  // ----------------------------------------------------------------------
  Future<void> createCategory(CategoryModel category) async {
    try {
      await _db
          .collection("categories")
          .doc(requireDocumentId(category.categoryId))
          .set(category.toMap());
    } catch (e) {
      throw Exception("Create category failed: $e");
    }
  }

  Future<List<CategoryModel>> getAllCategories() async {
    try {
      QuerySnapshot snapshot = await _db.collection("categories").get();

      return snapshot.docs
          .map(
            (doc) => CategoryModel.fromMap({
              ...(doc.data() as Map<String, dynamic>),
              'categoryId': doc.id,
            }),
          )
          .where((category) => category.isDeleted != true)
          .toList();
    } catch (e) {
      throw Exception("Fetching categories failed: $e");
    }
  }

  // ----------------------------------------------------------------------
  // 🔵 SHOP CRUD
  // ----------------------------------------------------------------------
  Future<void> createShop(ShopModel shop, {bool categoryReviewPending = false}) async {
    try {
      await _db.collection("shops").doc(requireDocumentId(shop.shopId)).set({
        ...shop.toMap(),
        if (categoryReviewPending) 'categoryReviewPending': true,
      });
    } catch (e) {
      throw Exception("Create shop failed: $e");
    }
  }

  Future<ShopModel?> getShop(String shopId) async {
    if (!validDocumentId(shopId)) return null;
    try {
      DocumentSnapshot snapshot =
          await _db.collection("shops").doc(requireDocumentId(shopId)).get();

      if (!snapshot.exists) return null;

      final data = snapshot.data() as Map<String, dynamic>;
      return ShopModel.fromMap({...data, 'shopId': snapshot.id});
    } catch (e) {
      throw Exception("Get shop failed: $e");
    }
  }

  Future<List<ShopModel>> getAllShops() async {
    try {
      QuerySnapshot snapshot =
          await _db
              .collection("shops")
              .where("is_deleted", isEqualTo: false)
              .get();

      return snapshot.docs
          .map((doc) => ShopModel.fromMap({
                ...(doc.data() as Map<String, dynamic>),
                'shopId': doc.id,
              }))
          .toList();
    } catch (e) {
      throw Exception("Fetching products failed: $e");
    }
  }

  Future<List<ShopModel>> getShopsByCategory(String categoryId) async {
    try {
      QuerySnapshot snapshot =
          await _db
              .collection("shops")
              .where(
                "shopCategories",
                arrayContains: {"categoryId": categoryId},
              )
              .get();

      return snapshot.docs
          .map((doc) => ShopModel.fromMap({
                ...(doc.data() as Map<String, dynamic>),
                'shopId': doc.id,
              }))
          .toList();
    } catch (e) {
      throw Exception("Fetching shops failed: $e");
    }
  }

  Future<void> updateShop(String shopId, Map<String, dynamic> data) async {
    try {
      await _db.collection("shops").doc(requireDocumentId(shopId)).update(data);
    } catch (e) {
      throw Exception("Update shop failed: $e");
    }
  }

  Future<void> deleteShop(String shopId) async {
    try {
      await _db.collection("shops").doc(requireDocumentId(shopId)).update({"is_deleted": true});
    } catch (e) {
      throw Exception("Delete shop failed: $e");
    }
  }

  // ----------------------------------------------------------------------
  // 🔵 PRODUCT CRUD
  // ----------------------------------------------------------------------
  Future<void> createProduct(ProductModel product) async {
    // All new products are checked against the verified shop quota on the
    // server. Never create products directly from a shopkeeper client.
    final payload = product.toMap()
      ..remove('createdAt')
      ..remove('updatedAt');
    await FirebaseFunctions.instance
        .httpsCallable('createShopProduct')
        .call(<String, dynamic>{'product': payload});
  }

  /// Customer visibility is intentionally separate from the shopkeeper's
  /// product CRUD methods. Expired shops must keep their products, wishlists,
  /// and recent-view records in Firestore.
  Future<bool> hasActiveCustomerRecharge(String? shopId) async {
    final id = shopId?.trim() ?? '';
    if (!validDocumentId(id)) return false;
    // A server-only read is critical for navigation: a cached old "active"
    // state must not allow access when the recharge was disabled elsewhere.
    final doc = await _db.collection('shops').doc(requireDocumentId(id)).get(
      const GetOptions(source: Source.server),
    );
    if (!doc.exists || doc.data() == null) return false;
    final shop = ShopModel.fromMap({...doc.data()!, 'shopId': doc.id});
    return shop.isDeleted != true && shop.hasActiveRecharge;
  }

  /// Filter only customer-facing discovery results, never persisted data.
  /// Missing shops and failed eligibility lookups are NOT treated as active.
  Future<List<ProductModel>> filterCustomerVisibleProducts(
    Iterable<ProductModel> products,
  ) async {
    final candidates = products.where((p) => p.isDeleted != true).toList();
    if (candidates.isEmpty) return <ProductModel>[];

    final shopIds = candidates
        .map((p) => p.shopId?.trim() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
    final shops = await getCustomerShopsByIds(shopIds);
    final shopsById = {for (final shop in shops) shop.shopId: shop};
    return CustomerCatalogVisibility.filter(candidates, shopsById);
  }

  /// Public catalogue for a shop; getProductsByShop remains unrestricted for
  /// the owner's inventory and other persisted/saved-data operations.
  // Keep the full catalogue methods for the shop detail screen. A preview
  // only needs the displayed products, in the same document-ID order.
  Future<ProductPage> getDashboardPage(
    String shopId, {
    required int limit,
    ProductPage? after,
  }) async {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    if (!await hasActiveCustomerRecharge(shopId)) {
      return const ProductPage(products: [], lastDocument: null, hasMore: false);
    }
    final base = _db.collection('products').where('shopId', isEqualTo: shopId);
    var cursor = after?.lastDocument;
    final products = <ProductModel>[];
    var more = true;
    while (products.length < limit && more) {
      final count = limit - products.length;
      final query = cursor == null ? base : base.startAfterDocument(cursor);
      final page = await query.limit(count).get();
      more = page.docs.length == count;
      if (page.docs.isEmpty) break;
      cursor = page.docs.last;
      for (final doc in page.docs) {
        final data = doc.data();
        if (data['is_deleted'] == true || data['isDeleted'] == true) continue;
        products.add(ProductModel.fromMap({...data, 'productId': doc.id}));
      }
    }
    return ProductPage(products: products, lastDocument: cursor, hasMore: more);
  }

  Future<List<ProductModel>> getCustomerProductsByShop(String shopId) async {
    if (!await hasActiveCustomerRecharge(shopId)) return <ProductModel>[];
    final products = await getProductsByShop(shopId);
    return products.where((p) => p.isDeleted != true).toList();
  }

  Future<List<ProductModel>> getCustomerProductsByCategory(
    String categoryId,
  ) async {
    return filterCustomerVisibleProducts(
      await getProductsByCategory(categoryId),
    );
  }

  Future<List<ProductModel>> getProductsByShop(String shopId) async {
    try {
      QuerySnapshot snapshot =
          await _db
              .collection("products")
              .where("shopId", isEqualTo: shopId)
              .get();

      return snapshot.docs
          .map(
            (doc) => ProductModel.fromMap({
              ...(doc.data() as Map<String, dynamic>),
              'productId': doc.id,
            }),
          )
          .toList();
    } catch (e) {
      throw Exception("Fetching products failed: $e");
    }
  }

  Future<List<ProductModel>> getAllProducts() async {
    try {
      QuerySnapshot snapshot =
          await _db
              .collection("products")
              .where("is_deleted", isEqualTo: false)
              .get();

      return snapshot.docs
          .map(
            (doc) => ProductModel.fromMap({
              ...(doc.data() as Map<String, dynamic>),
              'productId': doc.id,
            }),
          )
          .toList();
    } catch (e) {
      throw Exception("Fetching products failed: $e");
    }
  }

  /// Reads products in deterministic backend pages instead of downloading the
  /// entire collection. The extra document is used only to determine hasMore.
  Future<ProductPage> getProductsPage({
    int limit = 20,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection('products')
          .where('is_deleted', isEqualTo: false)
          .orderBy(FieldPath.documentId)
          .limit(limit + 1);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();
      final hasMore = snapshot.docs.length > limit;
      final docs = hasMore
          ? snapshot.docs.take(limit).toList()
          : snapshot.docs.toList();

      return ProductPage(
        products: docs
            .map((doc) => ProductModel.fromMap({...doc.data(), 'productId': doc.id}))
            .toList(),
        lastDocument: docs.isEmpty ? null : docs.last,
        hasMore: hasMore,
      );
    } catch (e) {
      throw Exception('Fetching product page failed: $e');
    }
  }

  /// Loads only the requested products. Firestore whereIn supports a limited
  /// number of values, so IDs are chunked to keep this safe.
  Future<List<ProductModel>> getProductsByIds(Iterable<String> productIds) async {
    final ids = productIds.where(validDocumentId).toSet().toList();
    if (ids.isEmpty) return <ProductModel>[];

    final result = <ProductModel>[];
    for (var i = 0; i < ids.length; i += 30) {
      final chunk = ids.sublist(i, min(i + 30, ids.length));
      final snapshot = await _db
          .collection('products')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      result.addAll(
        snapshot.docs.map(
          (doc) => ProductModel.fromMap({
            ...doc.data(),
            // Firestore document ID is the canonical product ID.  Using it
            // here prevents wishlist items from disappearing if an older
            // product document has a missing/stale `productId` field.
            'productId': doc.id,
          }),
        ),
      );
    }
    return result;
  }

  /// Loads only shops referenced by the currently cached products.
  /// For customer discovery: verify eligibility against fresh shop status.
  /// Do not use for Saved & Recent, which must remain available offline.
  Future<List<ShopModel>> getCustomerShopsByIds(
    Iterable<String> shopIds,
  ) => getShopsByIds(shopIds, requireServer: true);

  Future<List<ShopModel>> getShopsByIds(
    Iterable<String> shopIds, {
    bool requireServer = false,
  }) async {
    final ids = shopIds.where(validDocumentId).toSet().toList();
    if (ids.isEmpty) return <ShopModel>[];

    final result = <ShopModel>[];
    for (var i = 0; i < ids.length; i += 30) {
      final chunk = ids.sublist(i, min(i + 30, ids.length));
      final query = _db
          .collection('shops')
          .where(FieldPath.documentId, whereIn: chunk);
      final snapshot = requireServer
          ? await query.get(const GetOptions(source: Source.server))
          : await query.get();
      result.addAll(
        snapshot.docs.map(
          (doc) => ShopModel.fromMap({...doc.data(), 'shopId': doc.id}),
        ),
      );
    }
    return result;
  }

  Future<List<ProductModel>> getProductsByCategory(String categoryId) async {
    try {
      QuerySnapshot snapshot =
          await _db
              .collection("products")
              .where("categoryId", isEqualTo: categoryId)
              .get();

      return snapshot.docs
          .map(
            (doc) => ProductModel.fromMap({
              ...(doc.data() as Map<String, dynamic>),
              'productId': doc.id,
            }),
          )
          .toList();
    } catch (e) {
      throw Exception("Fetching category products failed: $e");
    }
  }

  Future<void> updateProduct(
    String productId,
    Map<String, dynamic> data,
  ) async {
    try {
      final normalizedData = _normalizeProductUpdate(data);
      await _db.collection("products").doc(requireDocumentId(productId)).update(normalizedData);
    } catch (e) {
      throw Exception("Update product failed: $e");
    }
  }

  Future<void> deleteProduct(String productId) async {
    try {
      await _db.collection("products").doc(requireDocumentId(productId)).update({
        "is_deleted": true,
      });
    } catch (e) {
      throw Exception("Delete product failed: $e");
    }
  }

  /// Soft delete a single product (sets is_deleted = true)
  Future<void> softDeleteProduct(String productId) async {
    try {
      await _db.collection('products').doc(requireDocumentId(productId)).update({
        'is_deleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception("Failed to delete product: $e");
    }
  }

  /// Soft delete multiple products by list of productIds
  Future<void> softDeleteProducts(List<String> productIds) async {
    if (productIds.isEmpty) return;

    final batch = _db.batch();
    for (String id in productIds) {
      final ref = _db.collection('products').doc(requireDocumentId(id));
      batch.update(ref, {
        'is_deleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// Toggle isSpecialItem for a single product
  Future<void> toggleProductSpecial(String productId, bool currentValue) async {
    try {
      await _db.collection('products').doc(requireDocumentId(productId)).update({
        'isSpecialItem': !currentValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception("Failed to toggle special status: $e");
    }
  }

  /// Toggle isSpecialItem for multiple products (batch)
  Future<void> toggleProductsSpecial(
    List<String> productIds,
    bool newValue,
  ) async {
    if (productIds.isEmpty) return;

    final batch = _db.batch();
    for (String id in productIds) {
      final ref = _db.collection('products').doc(requireDocumentId(id));
      batch.update(ref, {
        'isSpecialItem': newValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// Copy (duplicate) a single product with new unique productId
  Future<ProductModel> copyProduct(ProductModel original) async {
    try {
      final String newProductId = await generateUniqueProductId();

      final Map<String, dynamic> originalMap = original.toMap();
      originalMap
        ..remove('productId') // Remove old ID
        ..['productId'] = newProductId
        ..['categories'] = <String>[]
        ..['generalAttributes'] =
            _editableGeneralAttributes(original.generalAttributes)
        ..['createdAt'] = FieldValue.serverTimestamp()
        ..['updatedAt'] = FieldValue.serverTimestamp();

      final ProductModel newProduct = ProductModel.fromMap(originalMap);

      // Duplicates consume a product slot too and must go through the server.
      originalMap.remove('createdAt');
      originalMap.remove('updatedAt');
      await FirebaseFunctions.instance.httpsCallable('createShopProduct').call(
        <String, dynamic>{'product': originalMap},
      );

      return newProduct;
    } catch (e) {
      throw Exception("Failed to copy product: $e");
    }
  }

  /// Copy multiple products
  Future<List<ProductModel>> copyProducts(List<ProductModel> products) async {
    final List<ProductModel> copiedProducts = [];

    for (var product in products) {
      final String newProductId = await generateUniqueProductId();

      final Map<String, dynamic> data = product.toMap();
      data
        ..remove('productId')
        ..['productId'] = newProductId
        ..['categories'] = <String>[]
        ..['generalAttributes'] =
            _editableGeneralAttributes(product.generalAttributes)
        ..['createdAt'] = FieldValue.serverTimestamp()
        ..['updatedAt'] = FieldValue.serverTimestamp();

      // Each copy must pass the exact same server-side quota and ownership check.
      // Previous successful copies remain if a later copy exceeds the limit.
      data.remove('createdAt');
      data.remove('updatedAt');
      await FirebaseFunctions.instance.httpsCallable('createShopProduct').call(
        <String, dynamic>{'product': data},
      );
      copiedProducts.add(ProductModel.fromMap(data));
    }

    return copiedProducts;
  }

  //shopkeeper dashboard functionality

 /* Future<List<ShopModel>> getShopsByCategories(List<String> categoryIds) async {
    try {
      // Fetch all active shops (limit to reasonable number if you have thousands)
      final snapshot = await _db
          .collection("shops")
          .where("is_deleted", isEqualTo: false)
          .get(const GetOptions(source: Source.server));

      final now = DateTime.now();

      final List<ShopModel> allShops = snapshot.docs
          .map(
            (doc) => ShopModel.fromMap({
          ...doc.data(),
          'shopId': doc.id,
        }),
      )
          .where(
            (shop) => shop.hasActiveRechargeAt(now),
      )
          .toList();

      // If no categories selected → return all
      if (categoryIds.isEmpty) {
        return allShops;
      }

      // Filter shops that have ALL requested categoryIds
      final filtered =
          allShops.where((shop) {
            if (shop.shopCategories == null || shop.shopCategories!.isEmpty) {
              return false;
            }

            final shopCatIds =
                shop.shopCategories!
                    .map((cat) => cat['categoryId']?.toString().trim())
                    .whereType<String>()
                    .toSet();

            return categoryIds.any(
              (reqId) => shopCatIds.contains(reqId.trim()),
            );
          }).toList();

      return filtered;
    } catch (e) {
      print("ERROR fetching shops: $e");
      return [];
    }
  }*/
  Future<List<ShopModel>> getShopsByCategories(
      List<String> categoryIds,{double? latitude,double? longitude}
      ) async {
    var base = _db.collection('shops').where('is_deleted', isEqualTo: false);
    if(latitude!=null&&longitude!=null){
      // Conservative 50 km box in India. Exact distances are checked in the controller.
      final dx=0.47/cos((latitude.abs()+0.47)*pi/180);
      base=base.where('address.latitude',isGreaterThanOrEqualTo:latitude-0.47)
        .where('address.latitude',isLessThanOrEqualTo:latitude+0.47)
        .where('address.longitude',isGreaterThanOrEqualTo:longitude-dx)
        .where('address.longitude',isLessThanOrEqualTo:longitude+dx);
    }
    // Preserve geographic ranking and the national fallback across all
    // eligible shops. During index creation older deployments still work.
    const indexed = bool.fromEnvironment('INDEXED_SHOP_EXPIRY', defaultValue: true);
    final now = DateTime.now();
    late final QuerySnapshot<Map<String, dynamic>> snapshot;
    if (indexed) {
      try {
        snapshot = await base
            .where('packageExpiryDate', isGreaterThan: Timestamp.fromDate(now))
            .get();
      } on FirebaseException catch (error) {
        if (error.code != 'failed-precondition'||latitude!=null) rethrow;
        snapshot = await base.get();
      }
    } else {
      snapshot = await base.get();
    }

    if (snapshot.metadata.isFromCache && snapshot.docs.isEmpty) {
      throw StateError('Shop list unavailable from server and cache');
    }

    final requestedIds = categoryIds.map((id) => id.trim()).toSet();
    final visibleShops = <ShopModel>[];
    var readableShops = 0;

    for (final doc in snapshot.docs) {
      try {
        final shop = ShopModel.fromMap({
          ...doc.data(),
          'shopId': doc.id,
        });

        if (shop.hasActiveRechargeAt(now)) {
          final matchesCategory = requestedIds.isEmpty ||
              (shop.shopCategories?.any(
                    (category) => requestedIds.contains(
                  category['categoryId']?.toString().trim(),
                ),
              ) ??
                  false);

          if (matchesCategory) visibleShops.add(shop);
        }

        readableShops++;
      } catch (error) {
        print('Unable to read shop ${doc.id}: $error');
      }
    }

    if (snapshot.docs.isNotEmpty && readableShops == 0) {
      throw const FormatException('Could not read any returned shop records');
    }

    return visibleShops;
  }
}
