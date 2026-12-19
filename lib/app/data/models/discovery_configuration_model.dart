import '../../modules/customer/home_product_sections/discovery_section_model.dart';

class DiscoverySectionConfiguration {
  const DiscoverySectionConfiguration({
    required this.type,
    required this.enabled,
    required this.order,
    required this.productLimit,
    this.customTitle,
    this.customSubtitle,
  });

  final DiscoverySectionType type;
  final bool enabled;
  final int order;
  final int productLimit;
  final String? customTitle;
  final String? customSubtitle;

  DiscoverySectionConfiguration copyWith({
    bool? enabled,
    int? order,
    int? productLimit,
    String? customTitle,
    String? customSubtitle,
  }) => DiscoverySectionConfiguration(
        type: type,
        enabled: enabled ?? this.enabled,
        order: order ?? this.order,
        productLimit: productLimit ?? this.productLimit,
        customTitle: customTitle ?? this.customTitle,
        customSubtitle: customSubtitle ?? this.customSubtitle,
      );

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'enabled': enabled,
        'order': order,
        'productLimit': productLimit,
        if (customTitle?.trim().isNotEmpty == true) 'title': customTitle!.trim(),
        if (customSubtitle?.trim().isNotEmpty == true)
          'subtitle': customSubtitle!.trim(),
      };

  factory DiscoverySectionConfiguration.fromMap(Map<String, dynamic> map) {
    final name = map['type']?.toString() ?? '';
    final type = DiscoverySectionType.values.firstWhere(
      (value) => value.name == name,
      orElse: () => DiscoverySectionType.nearby,
    );
    return DiscoverySectionConfiguration(
      type: type,
      enabled: map['enabled'] != false,
      order: (map['order'] as num?)?.toInt() ?? type.index,
      productLimit: ((map['productLimit'] as num?)?.toInt() ?? 18).clamp(3, 60),
      customTitle: map['title']?.toString(),
      customSubtitle: map['subtitle']?.toString(),
    );
  }
}

class DiscoveryRankingWeights {
  const DiscoveryRankingWeights({
    this.nearbyBase = 100,
    this.cityBase = 58,
    this.stateBase = 32,
    this.nationalBase = 16,
    this.distancePenalty = 1.5,
    this.openShopBonus = 8,
    this.verifiedShopBonus = 7,
    this.inStockBonus = 8,
    this.discountMultiplier = .22,
    this.popularityMultiplier = .015,
    this.specialBonus = 5,
    this.recommendedBonus = 6,
    this.trendingBonus = 5,
    this.premiumBonus = 4,
    this.freshnessBonus = 8,
  });

  final double nearbyBase;
  final double cityBase;
  final double stateBase;
  final double nationalBase;
  final double distancePenalty;
  final double openShopBonus;
  final double verifiedShopBonus;
  final double inStockBonus;
  final double discountMultiplier;
  final double popularityMultiplier;
  final double specialBonus;
  final double recommendedBonus;
  final double trendingBonus;
  final double premiumBonus;
  final double freshnessBonus;

  factory DiscoveryRankingWeights.fromMap(Map<String, dynamic>? map) {
    double number(String key, double fallback) =>
        (map?[key] as num?)?.toDouble() ?? fallback;
    return DiscoveryRankingWeights(
      nearbyBase: number('nearbyBase', 100),
      cityBase: number('cityBase', 58),
      stateBase: number('stateBase', 32),
      nationalBase: number('nationalBase', 16),
      distancePenalty: number('distancePenalty', 1.5),
      openShopBonus: number('openShopBonus', 8),
      verifiedShopBonus: number('verifiedShopBonus', 7),
      inStockBonus: number('inStockBonus', 8),
      discountMultiplier: number('discountMultiplier', .22),
      popularityMultiplier: number('popularityMultiplier', .015),
      specialBonus: number('specialBonus', 5),
      recommendedBonus: number('recommendedBonus', 6),
      trendingBonus: number('trendingBonus', 5),
      premiumBonus: number('premiumBonus', 4),
      freshnessBonus: number('freshnessBonus', 8),
    );
  }

  Map<String, dynamic> toMap() => {
        'nearbyBase': nearbyBase,
        'cityBase': cityBase,
        'stateBase': stateBase,
        'nationalBase': nationalBase,
        'distancePenalty': distancePenalty,
        'openShopBonus': openShopBonus,
        'verifiedShopBonus': verifiedShopBonus,
        'inStockBonus': inStockBonus,
        'discountMultiplier': discountMultiplier,
        'popularityMultiplier': popularityMultiplier,
        'specialBonus': specialBonus,
        'recommendedBonus': recommendedBonus,
        'trendingBonus': trendingBonus,
        'premiumBonus': premiumBonus,
        'freshnessBonus': freshnessBonus,
      };
}

class DiscoveryConfiguration {
  const DiscoveryConfiguration({
    required this.sections,
    required this.weights,
    this.initialProductLoadLimit = 20,
    this.defaultRadiusKm = 10,
    this.enableCityReach = true,
    this.enableStateReach = true,
    this.enableNationalReach = true,
  });

  final List<DiscoverySectionConfiguration> sections;
  final DiscoveryRankingWeights weights;
  final int initialProductLoadLimit;
  final double defaultRadiusKm;
  final bool enableCityReach;
  final bool enableStateReach;
  final bool enableNationalReach;

  static DiscoveryConfiguration defaults() => DiscoveryConfiguration(
        sections: DiscoverySectionType.values
            .map((type) => DiscoverySectionConfiguration(
                  type: type,
                  enabled: true,
                  order: type.index,
                  productLimit: 18,
                ))
            .toList(),
        weights: const DiscoveryRankingWeights(),
      );

  factory DiscoveryConfiguration.fromMap(Map<String, dynamic>? map) {
    if (map == null || map.isEmpty) return defaults();
    final rawSections = map['sections'];
    final parsed = rawSections is List
        ? rawSections
            .whereType<Map>()
            .map((item) => DiscoverySectionConfiguration.fromMap(
                Map<String, dynamic>.from(item)))
            .toList()
        : <DiscoverySectionConfiguration>[];
    final byType = {for (final item in parsed) item.type: item};
    final sections = DiscoverySectionType.values
        .map((type) => byType[type] ?? DiscoverySectionConfiguration(
              type: type,
              enabled: true,
              order: type.index,
              productLimit: 18,
            ))
        .toList();
    return DiscoveryConfiguration(
      sections: sections,
      weights: DiscoveryRankingWeights.fromMap(
        map['rankingWeights'] is Map
            ? Map<String, dynamic>.from(map['rankingWeights'])
            : null,
      ),
      initialProductLoadLimit:
          ((map['initialProductLoadLimit'] as num?)?.toInt() ?? 20)
              .clamp(5, 100)
              .toInt(),
      defaultRadiusKm: (map['defaultRadiusKm'] as num?)?.toDouble() ?? 10,
      enableCityReach: map['enableCityReach'] != false,
      enableStateReach: map['enableStateReach'] != false,
      enableNationalReach: map['enableNationalReach'] != false,
    );
  }

  Map<String, dynamic> toMap() => {
        'sections': sections.map((item) => item.toMap()).toList(),
        'rankingWeights': weights.toMap(),
        'initialProductLoadLimit': initialProductLoadLimit,
        'defaultRadiusKm': defaultRadiusKm,
        'enableCityReach': enableCityReach,
        'enableStateReach': enableStateReach,
        'enableNationalReach': enableNationalReach,
      };
}
