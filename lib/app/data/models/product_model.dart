class ProductModel {
  final String productId;
  final String? shopId;
  final String? categoryId;
  final String? collectionId;
  final String? subCollectionId;
  final String? thirdCollectionId;
  final List<String>? categories;
  final String? productName;
  // Older records may store the description directly on the document.
  final String? _topLevelDescription;

  /// Product description stored in generalAttributes['description'].
  /// Also reads older alternative locations without changing legacy data.
  /// Empty / missing descriptions remain absent, rather than inventing text.
  String? get description {
    // An explicitly cleared description overrides any old duplicate field.
    if (generalAttributes?.containsKey('description') == true) {
      final text = generalAttributes!['description']
          ?.toString()
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      return text == null || text.isEmpty ? null : text;
    }
    for (final value in [
      generalAttributes?['productDescription'],
      _topLevelDescription,
      categorySpecificAttributes?['description'],
      categorySpecificAttributes?['productDescription'],
    ]) {
      final text = value?.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text != null && text.isNotEmpty) return text;
    }
    return null;
  }
  final Map<String, dynamic>? generalAttributes;
  final Map<String, dynamic>? categorySpecificAttributes;
  final String? videoUrl;
  final double? videoDuration;
  bool get hasVideo => videoUrl != null && videoUrl!.trim().isNotEmpty;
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
    this.collectionId,
    this.subCollectionId,
    this.thirdCollectionId,
    this.productName,
    String? description,
    this.categories,
    this.generalAttributes,
    this.categorySpecificAttributes,
    this.mainImage,
    this.videoUrl,
    this.videoDuration,
    this.galleryImages,
    this.isSpecialItem,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  }) : _topLevelDescription = description;

  factory ProductModel.fromMap(Map<String, dynamic> map) => ProductModel(
    productId: map['productId'] ?? '',
    shopId: map['shopId'],
    categoryId: map['categoryId'],
    collectionId: map['collectionId'],
    subCollectionId: map['subCollectionId'],
    thirdCollectionId: map['thirdCollectionId'],
    productName: map['productName'],
    description: map['description']?.toString(),
    generalAttributes: map['generalAttributes'],
    categorySpecificAttributes: map['categorySpecificAttributes'],
    mainImage: map['mainImage'],
    videoUrl: map['videoUrl'] as String?,
    videoDuration: (map['videoDuration'] as num?)?.toDouble(),
    galleryImages:
        map['galleryImages'] != null
            ? List<String>.from(map['galleryImages'])
            : [],
    categories:
        map['categories'] != null ? List<String>.from(map['categories']) : [],
    isSpecialItem: map['isSpecialItem'],
    isDeleted: map['is_deleted'],
    createdAt: map['createdAt'],
    updatedAt: map['updatedAt'],
  );

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'shopId': shopId,
    'categoryId': categoryId,
    'collectionId': collectionId,
    'subCollectionId': subCollectionId,
    'thirdCollectionId': thirdCollectionId,
    'productName': productName,
    'generalAttributes': generalAttributes,
    'categorySpecificAttributes': categorySpecificAttributes,
    'mainImage': mainImage,
    // Video fields are server-only and must not be written by clients.
    'galleryImages': galleryImages,
    'isSpecialItem': isSpecialItem,
    'categories': categories,
    'is_deleted': isDeleted,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  /// Shopkeeper-curated discovery placement stored in `categories`.
  bool hasDiscoveryCategory(String key) =>
      (categories ?? const <String>[]).contains(key);

  /// `premium` replaces the old customer-facing `isSpecialItem` concept.
  bool get isPremium => hasDiscoveryCategory('premium');

  // === ADD THIS copyWith METHOD ===
  ProductModel copyWith({
    String? productId,
    String? shopId,
    String? categoryId,
    String? collectionId,
    String? subCollectionId,
    String? thirdCollectionId,
    String? productName,
    String? description,
    List<String>? categories,
    Map<String, dynamic>? generalAttributes,
    Map<String, dynamic>? categorySpecificAttributes,
    String? mainImage,
    String? videoUrl,
    double? videoDuration,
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
      collectionId: collectionId ?? this.collectionId,
      subCollectionId: subCollectionId ?? this.subCollectionId,
      thirdCollectionId: thirdCollectionId ?? this.thirdCollectionId,
      categories: categories ?? this.categories,
      productName: productName ?? this.productName,
      description: description ?? _topLevelDescription,
      generalAttributes: generalAttributes ?? this.generalAttributes,
      categorySpecificAttributes:
          categorySpecificAttributes ?? this.categorySpecificAttributes,
      mainImage: mainImage ?? this.mainImage,
      videoUrl: videoUrl ?? this.videoUrl,
      videoDuration: videoDuration ?? this.videoDuration,
      galleryImages: galleryImages ?? this.galleryImages,
      isSpecialItem: isSpecialItem ?? this.isSpecialItem,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
