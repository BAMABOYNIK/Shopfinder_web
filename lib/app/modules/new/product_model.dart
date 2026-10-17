class ProductModel {
  final String productId;
  final String? shopId;
  final String? categoryId;
  final List<String>? categories;
  final String? productName;
  final Map<String, dynamic>? generalAttributes;
  final Map<String, dynamic>? categorySpecificAttributes;
  final String? mainImage;
  final List<String>? galleryImages;
  final bool? isSpecialItem;
  final bool? isDeleted;
  final dynamic createdAt;
  final dynamic updatedAt;

  ProductModel({
    required this.productId,
    this.shopId,
    this.categoryId,
    this.productName,
    this.categories,
    this.generalAttributes,
    this.categorySpecificAttributes,
    this.mainImage,
    this.galleryImages,
    this.isSpecialItem,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map) => ProductModel(
    productId: map['productId'] ?? '',
    shopId: map['shopId'],
    categoryId: map['categoryId'],
    productName: map['productName'],
    generalAttributes: map['generalAttributes'],
    categorySpecificAttributes: map['categorySpecificAttributes'],
    mainImage: map['mainImage'],
    galleryImages:
    map['galleryImages'] != null
        ? List<String>.from(map['galleryImages'])
        : [],
    categories: map['categories'] != null
        ? List<String>.from(map['categories'])
        : [],
    isSpecialItem: map['isSpecialItem'],
    isDeleted: map['is_deleted'],
    createdAt: map['createdAt'],
    updatedAt: map['updatedAt'],
  );



  Map<String, dynamic> toMap() => {
    'productId': productId,
    'shopId': shopId,
    'categoryId': categoryId,
    'productName': productName,
    'generalAttributes': generalAttributes,
    'categorySpecificAttributes': categorySpecificAttributes,
    'mainImage': mainImage,
    'galleryImages': galleryImages,
    'isSpecialItem': isSpecialItem,
    'categories': categories,
    'is_deleted': isDeleted,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
  // === ADD THIS copyWith METHOD ===
  ProductModel copyWith({
    String? productId,
    String? shopId,
    String? categoryId,
    String? productName,
    List<String>? categories,
    Map<String, dynamic>? generalAttributes,
    Map<String, dynamic>? categorySpecificAttributes,
    String? mainImage,
    List<String>? galleryImages,
    bool? isSpecialItem,
    bool? isDeleted,
    dynamic createdAt,
    dynamic updatedAt,
  }) {
    return ProductModel(
      productId: productId ?? this.productId,
      shopId: shopId ?? this.shopId,
      categoryId: categoryId ?? this.categoryId,
      categories: categories ?? this.categories,
      productName: productName ?? this.productName,
      generalAttributes: generalAttributes ?? this.generalAttributes,
      categorySpecificAttributes:
      categorySpecificAttributes ?? this.categorySpecificAttributes,
      mainImage: mainImage ?? this.mainImage,
      galleryImages: galleryImages ?? this.galleryImages,
      isSpecialItem: isSpecialItem ?? this.isSpecialItem,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}