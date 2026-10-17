class CategoryModel {
  final String categoryId;
  final String? name;
  final String? icon;
  final bool? isDeleted;
  final dynamic createdAt;

  CategoryModel({
    required this.categoryId,
    this.name,
    this.icon,
    this.isDeleted,
    this.createdAt,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map) => CategoryModel(
    categoryId: map['categoryId'] ?? '',
    name: map['name'],
    icon: map['icon'],
    isDeleted: map['is_deleted'],
    createdAt: map['createdAt'],
  );

  Map<String, dynamic> toMap() => {
    'categoryId': categoryId,
    'name': name,
    'icon': icon,
    'is_deleted': isDeleted,
    'createdAt': createdAt,
  };
}
