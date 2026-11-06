// lib/app/data/services/global_categories_service.dart
import 'package:get/get.dart';

import '../models/category_model.dart';
import '../services/firestore_service.dart';

class GlobalCategoriesService extends GetxService {
  static GlobalCategoriesService get to => Get.find();

  final _categories = RxList<CategoryModel>([]);
  final _isInitialized = false.obs;

  List<CategoryModel> get categories => _categories;

  bool get isInitialized => _isInitialized.value;

  Future<void> initialize() async {
    if (_isInitialized.value) return;

    try {
      final firestore = FirestoreService();
      final fetchedCategories = await firestore.getAllCategories();

      _categories.assignAll(fetchedCategories);
      _isInitialized.value = true;

      print("Global categories loaded: ${_categories.length} items");
    } catch (e) {
      print("Error loading global categories: $e");
      // You can decide what to do → retry, show error, use empty list, etc.
      _categories.clear();
      _isInitialized.value =
          true; // still mark as done to avoid infinite retries
    }
  }

  // Optional: force refresh (rarely needed)
  Future<void> refresh() async {
    _isInitialized.value = false;
    await initialize();
  }

  CategoryModel? getCategoryById(String id) {
    try {
      return _categories.firstWhere((cat) => cat.categoryId == id);
    } catch (_) {
      return null;
    }
  }
}
