import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/shop_model.dart';
import '../models/user_model.dart';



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
    try {
      DocumentSnapshot snapshot =
          await _db.collection("users").doc(userId).get();

      if (!snapshot.exists) return null;

      return UserModel.fromMap(snapshot.data() as Map<String, dynamic>);
    } catch (e) {
      throw Exception("Get user failed: $e");
    }
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    try {
      await _db.collection("users").doc(userId).update(data);
    } catch (e) {
      throw Exception("Update user failed: $e");
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      await _db.collection("users").doc(userId).update({"is_deleted": true});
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
          .doc(category.categoryId)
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
          .toList();
    } catch (e) {
      throw Exception("Fetching categories failed: $e");
    }
  }

  // ----------------------------------------------------------------------
  // 🔵 SHOP CRUD
  // ----------------------------------------------------------------------
  Future<void> createShop(ShopModel shop) async {
    try {
      await _db.collection("shops").doc(shop.shopId).set(shop.toMap());
    } catch (e) {
      throw Exception("Create shop failed: $e");
    }
  }

  Future<ShopModel?> getShop(String shopId) async {
    try {
      DocumentSnapshot snapshot =
          await _db.collection("shops").doc(shopId).get();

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
      await _db.collection("shops").doc(shopId).update(data);
    } catch (e) {
      throw Exception("Update shop failed: $e");
    }
  }

  Future<void> deleteShop(String shopId) async {
    try {
      await _db.collection("shops").doc(shopId).update({"is_deleted": true});
    } catch (e) {
      throw Exception("Delete shop failed: $e");
    }
  }

  // ----------------------------------------------------------------------
  // 🔵 PRODUCT CRUD
  // ----------------------------------------------------------------------
  Future<void> createProduct(ProductModel product) async {
    try {
      await _db
          .collection("products")
          .doc(product.productId)
          .set(product.toMap());
    } catch (e) {
      throw Exception("Create product failed: $e");
    }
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
    final ids = productIds.where((id) => id.trim().isNotEmpty).toSet().toList();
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
  Future<List<ShopModel>> getShopsByIds(Iterable<String> shopIds) async {
    final ids = shopIds.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return <ShopModel>[];

    final result = <ShopModel>[];
    for (var i = 0; i < ids.length; i += 30) {
      final chunk = ids.sublist(i, min(i + 30, ids.length));
      final snapshot = await _db
          .collection('shops')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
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
      await _db.collection("products").doc(productId).update(normalizedData);
    } catch (e) {
      throw Exception("Update product failed: $e");
    }
  }

  Future<void> deleteProduct(String productId) async {
    try {
      await _db.collection("products").doc(productId).update({
        "is_deleted": true,
      });
    } catch (e) {
      throw Exception("Delete product failed: $e");
    }
  }

  /// Soft delete a single product (sets is_deleted = true)
  Future<void> softDeleteProduct(String productId) async {
    try {
      await _db.collection('products').doc(productId).update({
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
      final ref = _db.collection('products').doc(id);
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
      await _db.collection('products').doc(productId).update({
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
      final ref = _db.collection('products').doc(id);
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

      await _db.collection('products').doc(newProductId).set(originalMap);

      return newProduct;
    } catch (e) {
      throw Exception("Failed to copy product: $e");
    }
  }

  /// Copy multiple products
  Future<List<ProductModel>> copyProducts(List<ProductModel> products) async {
    final List<ProductModel> copiedProducts = [];

    final batch = _db.batch();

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

      final ref = _db.collection('products').doc(newProductId);
      batch.set(ref, data);

      copiedProducts.add(ProductModel.fromMap(data));
    }

    await batch.commit();
    return copiedProducts;
  }

  //shopkeeper dashboard functionality

  Future<List<ShopModel>> getShopsByCategories(List<String> categoryIds) async {
    try {
      // Fetch all active shops (limit to reasonable number if you have thousands)
      final snapshot =
          await _db
              .collection("shops")
              .where("is_deleted", isEqualTo: false)
              .get(); // ← No category filter here

      List<ShopModel> allShops =
          snapshot.docs
              .map((doc) => ShopModel.fromMap({...doc.data(), 'shopId': doc.id}))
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
  }
}
