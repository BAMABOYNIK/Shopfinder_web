import 'dart:convert';

class ShopCategoryRequest {
  static String clean(String name) => name.trim().replaceAll(RegExp(r'\s+'), ' ');
  static String key(String name) => clean(name).toLowerCase();
  static String officialId(String name) =>
      'CAT_CUSTOM_${base64Url.encode(utf8.encode(key(name)))}';

  static bool matches(Map category, String? id) =>
      category['categoryId'] == id ||
      (id != null && category['previousCategoryId'] == id);

  static List<dynamic> assign(List<dynamic> categories, String shopId,
      Map<String, dynamic> target) {
    final localId = 'LOCAL_$shopId';
    final result = categories.where((item) => item is! Map ||
        (item['categoryId'] != localId &&
         item['categoryId'] != target['categoryId'])).toList();
    return [...result, {...target, 'previousCategoryId': localId}];
  }
}
