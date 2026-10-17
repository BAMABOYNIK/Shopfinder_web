class ShopCollectionModel {
  final String collectionId;
  final String shopId;
  final String name;
  final String? parentCollectionId;
  final int sortOrder;
  final bool isActive;
  final dynamic createdAt;
  final dynamic updatedAt;

  const ShopCollectionModel({
    required this.collectionId,
    required this.shopId,
    required this.name,
    this.parentCollectionId,
    this.sortOrder = 0,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  bool get isRoot => parentCollectionId == null || parentCollectionId!.isEmpty;

  factory ShopCollectionModel.fromMap(Map<String, dynamic> map) {
    return ShopCollectionModel(
      collectionId: map['collectionId']?.toString() ?? '',
      shopId: map['shopId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      parentCollectionId: _nullableString(map['parentCollectionId']),
      sortOrder: _safeInt(map['sortOrder']),
      isActive: map['isActive'] != false,
      createdAt: map['createdAt'],
      updatedAt: map['updatedAt'],
    );
  }

  Map<String, dynamic> toMap() => {
        'collectionId': collectionId,
        'shopId': shopId,
        'name': name,
        'parentCollectionId': parentCollectionId,
        'sortOrder': sortOrder,
        'isActive': isActive,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  ShopCollectionModel copyWith({
    String? collectionId,
    String? shopId,
    String? name,
    String? parentCollectionId,
    int? sortOrder,
    bool? isActive,
    dynamic createdAt,
    dynamic updatedAt,
  }) {
    return ShopCollectionModel(
      collectionId: collectionId ?? this.collectionId,
      shopId: shopId ?? this.shopId,
      name: name ?? this.name,
      parentCollectionId: parentCollectionId ?? this.parentCollectionId,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

String? _nullableString(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

int _safeInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
