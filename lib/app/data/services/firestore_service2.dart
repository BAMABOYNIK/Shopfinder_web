import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/shop_model.dart';
import '../models/user_model.dart';
import 'username_format.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ----------------------------------------------------------------------
  // 🔵 GENERATE UNIQUE USERNAME
  // ----------------------------------------------------------------------
  Future<String> generateUniqueUsername(String fullName) async {
    try {
      String username = UsernameFormat.generateUsername(fullName);

      bool exists = await _db
          .collection("users")
          .where("username", isEqualTo: username)
          .get()
          .then((q) => q.docs.isNotEmpty);

      while (exists) {
        username = UsernameFormat.generateUsername(fullName);
        exists = await _db
            .collection("users")
            .where("username", isEqualTo: username)
            .get()
            .then((q) => q.docs.isNotEmpty);
      }

      return username;
    } catch (e) {
      throw Exception("Username generation failed: $e");
    }
  }

  // ADD THIS METHOD IN FirestoreService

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
  Future<void> createUser(UserModel user) async {
    try {
      await _db.collection("users").doc(user.userId).set(user.toMap());
    } catch (e) {
      throw Exception("Create user failed: $e");
    }
  }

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
          .map((e) => CategoryModel.fromMap(e.data() as Map<String, dynamic>))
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

      return ShopModel.fromMap(snapshot.data() as Map<String, dynamic>);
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
          .map((doc) => ShopModel.fromMap(doc.data() as Map<String, dynamic>))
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
          .map((doc) => ShopModel.fromMap(doc.data() as Map<String, dynamic>))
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
            (doc) => ProductModel.fromMap(doc.data() as Map<String, dynamic>),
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
            (doc) => ProductModel.fromMap(doc.data() as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      throw Exception("Fetching products failed: $e");
    }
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
            (doc) => ProductModel.fromMap(doc.data() as Map<String, dynamic>),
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
      await _db.collection("products").doc(productId).update(data);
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
          snapshot.docs.map((doc) => ShopModel.fromMap(doc.data())).toList();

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
