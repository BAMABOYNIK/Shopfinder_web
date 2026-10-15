import 'dart:math' as math;

import '../models/product_model.dart';
import '../models/shop_model.dart';

/// Shared relevance engine for product-to-product recommendations and
/// free-text product search.
///
/// It intentionally relies only on fields already present on ProductModel, so
/// existing products do not need a Firestore migration. If richer attributes
/// (productType, gender/audience, tags, brand, etc.) are present, they are used
/// automatically.
class ProductSimilarityService {
  ProductSimilarityService._();

  static final ProductSimilarityService instance =
      ProductSimilarityService._();

  static const double _nearbyMinimumSimilarity = 38.0;

  List<ProductModel> rankSimilarNearby({
    required ProductModel reference,
    required Iterable<ProductModel> candidates,
    required Map<String, ShopModel> shopsById,
    double? userLatitude,
    double? userLongitude,
    double? maxDistanceKm,
  }) {
    final ranked = <_ScoredProduct>[];
    final hasLocation = _validCoordinate(userLatitude, userLongitude);
    final radius = maxDistanceKm != null && maxDistanceKm > 0
        ? maxDistanceKm
        : null;

    for (final candidate in candidates) {
      if (candidate.productId.isEmpty ||
          candidate.productId == reference.productId ||
          candidate.isDeleted == true) {
        continue;
      }

      final candidateShopId = candidate.shopId?.trim() ?? '';
      final referenceShopId = reference.shopId?.trim() ?? '';
      if (candidateShopId.isEmpty || candidateShopId == referenceShopId) {
        continue;
      }

      double? distanceKm;
      if (hasLocation) {
        final shop = shopsById[candidateShopId];
        distanceKm = _distanceToShopKm(
          shop,
          userLatitude!,
          userLongitude!,
        );

        // When a customer location is available, "nearby" must be verifiable.
        if (distanceKm == null) continue;
        if (radius != null && distanceKm > radius) continue;
      }

      final similarity = similarityScore(reference, candidate);
      if (similarity < _nearbyMinimumSimilarity) continue;

      // Similarity is intentionally the dominant signal. Distance can improve
      // ordering among already relevant products, but cannot turn an unrelated
      // nearby item into a strong match.
      final distanceBonus = distanceKm == null
          ? 0.0
          : _distanceBonus(distanceKm, radius ?? 10.0, maxBonus: 20.0);

      ranked.add(
        _ScoredProduct(
          candidate,
          similarity * 0.80 + distanceBonus,
          distanceKm: distanceKm,
        ),
      );
    }

    ranked.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final aDistance = a.distanceKm ?? double.infinity;
      final bDistance = b.distanceKm ?? double.infinity;
      return aDistance.compareTo(bDistance);
    });

    return ranked.map((item) => item.product).toList(growable: false);
  }

  /// Product-to-product similarity. The rough intent is:
  /// product type > global category > audience > title/tags > brand/price.
  double similarityScore(ProductModel reference, ProductModel candidate) {
    double score = 0;

    final referenceCategory = reference.categoryId?.trim() ?? '';
    final candidateCategory = candidate.categoryId?.trim() ?? '';
    if (referenceCategory.isNotEmpty && referenceCategory == candidateCategory) {
      score += 25;
    }

    final referenceType = _explicitProductType(reference);
    final candidateType = _explicitProductType(candidate);
    if (referenceType.isNotEmpty && candidateType.isNotEmpty) {
      if (referenceType == candidateType) {
        score += 40;
      } else if (_tokenOverlap(
            _tokenize(referenceType),
            _tokenize(candidateType),
          ) >=
          0.70) {
        score += 28;
      }
    } else {
      final referenceTypeTokens = _inferredTypeTokens(reference);
      final candidateTypeTokens = _inferredTypeTokens(candidate);
      if (referenceTypeTokens.intersection(candidateTypeTokens).isNotEmpty) {
        score += 30;
      }
    }

    final referenceAudience = _audience(reference);
    final candidateAudience = _audience(candidate);
    if (referenceAudience.isNotEmpty && candidateAudience.isNotEmpty) {
      if (referenceAudience == candidateAudience) {
        score += 10;
      } else if (referenceAudience == 'unisex' || candidateAudience == 'unisex') {
        score += 4;
      } else {
        score -= 8;
      }
    }

    final referenceTitleTokens = _tokenize(reference.productName ?? '');
    final candidateTitleTokens = _tokenize(candidate.productName ?? '');
    final titleOverlap = _tokenOverlap(referenceTitleTokens, candidateTitleTokens);
    score += titleOverlap * 24;

    final referenceKeywords = _productKeywords(reference);
    final candidateKeywords = _productKeywords(candidate);
    final keywordOverlap = _tokenOverlap(referenceKeywords, candidateKeywords);
    score += keywordOverlap * 16;

    final referenceBrand = _brand(reference);
    final candidateBrand = _brand(candidate);
    if (referenceBrand.isNotEmpty && referenceBrand == candidateBrand) {
      score += 8;
    }

    final referencePrice = _price(reference);
    final candidatePrice = _price(candidate);
    if (referencePrice != null &&
        candidatePrice != null &&
        referencePrice > 0 &&
        candidatePrice > 0) {
      final ratio = math.min(referencePrice, candidatePrice) /
          math.max(referencePrice, candidatePrice);
      if (ratio >= 0.80) {
        score += 6;
      } else if (ratio >= 0.60) {
        score += 3;
      }
    }

    return score.clamp(0.0, 120.0).toDouble();
  }

  /// Returns query-ranked products and removes products that have no meaningful
  /// relationship to the query. Existing filters can be applied before or
  /// after this call without changing the ranking of retained items.
  List<ProductModel> rankSearchResults({
    required String query,
    required Iterable<ProductModel> candidates,
    String Function(ProductModel product)? shopNameFor,
    String Function(ProductModel product)? categoryNameFor,
    double? Function(ProductModel product)? distanceKmFor,
  }) {
    final ranked = <_ScoredProduct>[];

    for (final product in candidates) {
      final score = searchScore(
        product: product,
        query: query,
        shopName: shopNameFor?.call(product) ?? '',
        categoryName: categoryNameFor?.call(product) ?? '',
        distanceKm: distanceKmFor?.call(product),
      );
      if (score <= 0) continue;
      ranked.add(
        _ScoredProduct(
          product,
          score,
          distanceKm: distanceKmFor?.call(product),
        ),
      );
    }

    ranked.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      final aDistance = a.distanceKm ?? double.infinity;
      final bDistance = b.distanceKm ?? double.infinity;
      return aDistance.compareTo(bDistance);
    });

    return ranked.map((item) => item.product).toList(growable: false);
  }

  /// Public so shop-level search can reuse exactly the same matching rules.
  double searchScore({
    required ProductModel product,
    required String query,
    String shopName = '',
    String categoryName = '',
    double? distanceKm,
  }) {
    final normalizedQuery = _normalize(query);
    final queryTokens = _tokenize(query);
    if (normalizedQuery.isEmpty || queryTokens.isEmpty) return 0;

    final name = _normalize(product.productName ?? '');
    final brand = _brand(product);
    final category = _normalize(categoryName);
    final shop = _normalize(shopName);
    final description = _normalize(
      product.generalAttributes?['description']?.toString() ?? '',
    );
    final productType = _explicitProductType(product);
    final audience = _audience(product);

    double score = 0;

    if (name == normalizedQuery) {
      score += 100;
    } else if (name.startsWith(normalizedQuery)) {
      score += 72;
    } else if (name.contains(normalizedQuery)) {
      score += 55;
    }

    if (brand == normalizedQuery) {
      score += 45;
    } else if (brand.contains(normalizedQuery) && brand.isNotEmpty) {
      score += 28;
    }

    if (productType == normalizedQuery) {
      score += 48;
    } else if (productType.contains(normalizedQuery) && productType.isNotEmpty) {
      score += 30;
    }

    if (category == normalizedQuery) {
      score += 38;
    } else if (category.contains(normalizedQuery) && category.isNotEmpty) {
      score += 24;
    }

    if (shop == normalizedQuery) {
      score += 30;
    } else if (shop.contains(normalizedQuery) && shop.isNotEmpty) {
      score += 18;
    }

    if (audience == normalizedQuery) score += 18;
    if (description.contains(normalizedQuery) && description.isNotEmpty) {
      score += 12;
    }

    final nameTokens = _tokenize(name);
    final brandTokens = _tokenize(brand);
    final categoryTokens = _tokenize(category);
    final shopTokens = _tokenize(shop);
    final attributeTokens = _productKeywords(product);

    var matchedTokens = 0;
    for (final token in queryTokens) {
      double tokenScore = 0;
      if (nameTokens.contains(token)) tokenScore = math.max(tokenScore, 22.0);
      if (brandTokens.contains(token)) tokenScore = math.max(tokenScore, 16.0);
      if (categoryTokens.contains(token)) tokenScore = math.max(tokenScore, 14.0);
      if (shopTokens.contains(token)) tokenScore = math.max(tokenScore, 10.0);
      if (attributeTokens.contains(token)) tokenScore = math.max(tokenScore, 8.0);

      if (tokenScore > 0) {
        matchedTokens++;
        score += tokenScore;
      }
    }

    if (matchedTokens == queryTokens.length) {
      score += 18;
    } else if (matchedTokens == 0) {
      return 0;
    }

    // Nearer products receive only a small tie-breaking benefit. Relevance
    // remains dominant for normal product search as well.
    if (distanceKm != null && distanceKm.isFinite) {
      score += _distanceBonus(distanceKm, 20, maxBonus: 6);
    }

    return score;
  }

  String _explicitProductType(ProductModel product) {
    const keys = <String>[
      'productType',
      'product_type',
      'type',
      'itemType',
      'item_type',
      'subCategory',
      'subcategory',
      'garmentType',
      'clothingType',
      'footwearType',
      'styleType',
    ];

    for (final source in <Map<String, dynamic>>[
      product.generalAttributes ?? const <String, dynamic>{},
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    ]) {
      for (final key in keys) {
        final value = source[key]?.toString().trim();
        if (value != null && value.isNotEmpty) return _normalize(value);
      }
    }
    return '';
  }

  Set<String> _inferredTypeTokens(ProductModel product) {
    final tokens = _tokenize(product.productName ?? '')
        .where((token) => !_descriptorTokens.contains(token))
        .toList();
    if (tokens.isEmpty) return <String>{};
    return tokens.skip(math.max(0, tokens.length - 2)).toSet();
  }

  String _audience(ProductModel product) {
    const keys = <String>[
      'audience',
      'gender',
      'department',
      'for',
      'targetGender',
      'targetAudience',
      'ageGroup',
    ];

    for (final source in <Map<String, dynamic>>[
      product.generalAttributes ?? const <String, dynamic>{},
      product.categorySpecificAttributes ?? const <String, dynamic>{},
    ]) {
      for (final key in keys) {
        final normalized = _normalize(source[key]?.toString() ?? '');
        final canonical = _canonicalAudience(normalized);
        if (canonical.isNotEmpty) return canonical;
      }
    }

    final title = _normalize(product.productName ?? '');
    return _canonicalAudience(title);
  }

  String _canonicalAudience(String value) {
    if (value.isEmpty) return '';
    final tokens = _tokenize(value);
    if (tokens.contains('unisex')) return 'unisex';
    if (tokens.contains('women') ||
        tokens.contains('woman') ||
        tokens.contains('female') ||
        tokens.contains('ladies') ||
        tokens.contains('lady')) {
      return 'women';
    }
    if (tokens.contains('men') ||
        tokens.contains('man') ||
        tokens.contains('male') ||
        tokens.contains('gentlemen')) {
      return 'men';
    }
    if (tokens.contains('kids') ||
        tokens.contains('kid') ||
        tokens.contains('children') ||
        tokens.contains('child') ||
        tokens.contains('boys') ||
        tokens.contains('girls') ||
        tokens.contains('baby')) {
      return 'kids';
    }
    return '';
  }

  String _brand(ProductModel product) {
    return _normalize(product.generalAttributes?['brand']?.toString() ?? '');
  }

  double? _price(ProductModel product) {
    final attributes = product.generalAttributes ?? const <String, dynamic>{};
    final value = attributes['sellingPrice'] ??
        attributes['price'] ??
        attributes['salePrice'] ??
        attributes['mrp'];
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  Set<String> _productKeywords(ProductModel product) {
    final parts = <String>[
      product.productName ?? '',
      product.generalAttributes?['brand']?.toString() ?? '',
      product.generalAttributes?['description']?.toString() ?? '',
      ...?product.categories,
    ];

    void addMapValues(Map<String, dynamic>? source) {
      if (source == null) return;
      for (final entry in source.entries) {
        if (_ignoredAttributeKeys.contains(entry.key)) continue;
        final value = entry.value;
        if (value is String || value is num || value is bool) {
          parts.add(value.toString());
        } else if (value is Iterable) {
          parts.add(value.join(' '));
        }
      }
    }

    addMapValues(product.generalAttributes);
    addMapValues(product.categorySpecificAttributes);

    return _tokenize(parts.join(' '));
  }

  Set<String> _tokenize(String value) {
    final normalized = _normalize(value);
    if (normalized.isEmpty) return <String>{};

    return normalized
        .split(' ')
        .map(_singularize)
        .where((token) => token.length > 1 && !_stopWords.contains(token))
        .toSet();
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r"['’]s\b"), '')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _singularize(String token) {
    if (token.length > 4 && token.endsWith('ies')) {
      return '${token.substring(0, token.length - 3)}y';
    }
    if (token.length > 4 &&
        (token.endsWith('sses') ||
            token.endsWith('xes') ||
            token.endsWith('ches') ||
            token.endsWith('shes') ||
            token.endsWith('zes'))) {
      return token.substring(0, token.length - 2);
    }
    if (token.length > 4 &&
        token.endsWith('s') &&
        !token.endsWith('ss') &&
        !token.endsWith('us')) {
      return token.substring(0, token.length - 1);
    }
    return token;
  }

  double _tokenOverlap(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    final intersection = a.intersection(b).length.toDouble();
    return intersection / math.max(1, math.min(a.length, b.length));
  }

  bool _validCoordinate(double? latitude, double? longitude) {
    return latitude != null &&
        longitude != null &&
        latitude != 0 &&
        longitude != 0 &&
        latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  double? _distanceToShopKm(
    ShopModel? shop,
    double userLatitude,
    double userLongitude,
  ) {
    if (shop == null) return null;
    final address = shop.address;
    if (address == null) return null;

    final latitude = _asDouble(address['latitude'] ?? address['lat']);
    final longitude = _asDouble(
      address['longitude'] ?? address['lng'] ?? address['lon'],
    );
    if (!_validCoordinate(latitude, longitude)) return null;

    return _haversineKm(
      userLatitude,
      userLongitude,
      latitude!,
      longitude!,
    );
  }

  double _distanceBonus(
    double distanceKm,
    double radiusKm, {
    required double maxBonus,
  }) {
    if (!distanceKm.isFinite || distanceKm < 0) return 0;
    final safeRadius = radiusKm <= 0 ? 10.0 : radiusKm;
    final closeness = (1 - (distanceKm / safeRadius)).clamp(0.0, 1.0);
    return closeness * maxBonus;
  }

  double _haversineKm(
    double latitude1,
    double longitude1,
    double latitude2,
    double longitude2,
  ) {
    const earthRadiusKm = 6371.0;
    final latDelta = _toRadians(latitude2 - latitude1);
    final lngDelta = _toRadians(longitude2 - longitude1);
    final a = math.sin(latDelta / 2) * math.sin(latDelta / 2) +
        math.cos(_toRadians(latitude1)) *
            math.cos(_toRadians(latitude2)) *
            math.sin(lngDelta / 2) *
            math.sin(lngDelta / 2);
    return earthRadiusKm *
        2 *
        math.atan2(math.sqrt(a), math.sqrt(math.max(0, 1 - a)));
  }

  double _toRadians(double degrees) => degrees * math.pi / 180;

  double? _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  static const Set<String> _stopWords = <String>{
    'a',
    'an',
    'and',
    'the',
    'for',
    'with',
    'of',
    'to',
    'in',
    'on',
    'by',
    'from',
    'at',
    'is',
    'it',
  };

  static const Set<String> _descriptorTokens = <String>{
    'men',
    'man',
    'women',
    'woman',
    'male',
    'female',
    'kid',
    'kids',
    'child',
    'children',
    'boy',
    'boys',
    'girl',
    'girls',
    'baby',
    'unisex',
    'black',
    'white',
    'blue',
    'red',
    'green',
    'yellow',
    'pink',
    'grey',
    'gray',
    'brown',
    'navy',
    'cotton',
    'silk',
    'linen',
    'wool',
    'leather',
    'casual',
    'formal',
    'premium',
    'new',
    'classic',
    'small',
    'medium',
    'large',
  };

  static const Set<String> _ignoredAttributeKeys = <String>{
    'sellingPrice',
    'mrp',
    'price',
    'stock',
    'stockQuantity',
    'quantity',
    'visibility',
    'latitude',
    'longitude',
    'shopId',
  };
}

class _ScoredProduct {
  final ProductModel product;
  final double score;
  final double? distanceKm;

  const _ScoredProduct(
    this.product,
    this.score, {
    this.distanceKm,
  });
}
