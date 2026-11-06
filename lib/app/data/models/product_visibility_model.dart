enum ProductReach { nearby, city, state, national }

extension ProductReachX on ProductReach {
  String get value => name;
  String get label {
    switch (this) {
      case ProductReach.nearby: return 'Nearby';
      case ProductReach.city: return 'City';
      case ProductReach.state: return 'State';
      case ProductReach.national: return 'National';
    }
  }

  static ProductReach parse(dynamic value) {
    final text = value?.toString().toLowerCase().trim();
    return ProductReach.values.firstWhere(
      (item) => item.name == text,
      orElse: () => ProductReach.nearby,
    );
  }
}

class ProductVisibilityModel {
  final ProductReach reach;
  final double nearbyRadiusKm;
  final String city;
  final String state;
  final String country;

  const ProductVisibilityModel({
    this.reach = ProductReach.nearby,
    this.nearbyRadiusKm = 10,
    this.city = '',
    this.state = '',
    this.country = 'India',
  });

  factory ProductVisibilityModel.fromMap(dynamic raw) {
    final map = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    return ProductVisibilityModel(
      reach: ProductReachX.parse(map['level'] ?? map['reach']),
      nearbyRadiusKm: (map['nearbyRadiusKm'] as num?)?.toDouble() ?? 10,
      city: map['city']?.toString() ?? '',
      state: map['state']?.toString() ?? '',
      country: map['country']?.toString() ?? 'India',
    );
  }

  Map<String, dynamic> toMap() => {
    'level': reach.value,
    'nearbyRadiusKm': nearbyRadiusKm,
    'city': city,
    'state': state,
    'country': country,
  };

  ProductVisibilityModel copyWith({
    ProductReach? reach,
    double? nearbyRadiusKm,
    String? city,
    String? state,
    String? country,
  }) => ProductVisibilityModel(
    reach: reach ?? this.reach,
    nearbyRadiusKm: nearbyRadiusKm ?? this.nearbyRadiusKm,
    city: city ?? this.city,
    state: state ?? this.state,
    country: country ?? this.country,
  );
}
