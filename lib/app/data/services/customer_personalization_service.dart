import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/product_model.dart';

/// Lightweight, explainable personalization for Monomart.
///
/// It does not require an external AI API. Customer actions build category,
/// brand and price-band preferences in Firestore. Those signals are then used
/// to rank products already eligible for discovery.
class CustomerPersonalizationService {
  CustomerPersonalizationService._();

  static final CustomerPersonalizationService instance =
      CustomerPersonalizationService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>>? get _profileRef {
    final uid = _uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).collection('personalization').doc('profile');
  }

  Future<void> recordProductSignal(
    ProductModel product, {
    required String event,
  }) async {
    final uid = _uid;
    final profile = _profileRef;
    if (uid == null || profile == null || product.productId.isEmpty) return;

    final weight = _eventWeight(event);
    final categoryId = product.categoryId?.trim();
    final brand = _brandOf(product);
    final priceBand = _priceBand(_sellingPrice(product));
    final now = FieldValue.serverTimestamp();

    final updates = <String, dynamic>{
      'updatedAt': now,
      'eventCounts': <String, dynamic>{
        event: FieldValue.increment(1),
      },
      'lastProductId': product.productId,
      'priceBandScores': <String, dynamic>{
        priceBand: FieldValue.increment(weight),
      },
    };

    if (categoryId != null && categoryId.isNotEmpty) {
      updates['categoryScores'] = <String, dynamic>{
        categoryId: FieldValue.increment(weight),
      };
    }

    if (brand.isNotEmpty) {
      updates['brandScores'] = <String, dynamic>{
        _safeKey(brand): FieldValue.increment(weight),
      };
    }

    final batch = _db.batch();
    batch.set(profile, updates, SetOptions(merge: true));
    batch.set(
      _db.collection('users').doc(uid).collection('behaviorEvents').doc(),
      {
        'event': event,
        'productId': product.productId,
        'shopId': product.shopId,
        'categoryId': product.categoryId,
        'brand': brand,
        'price': _sellingPrice(product),
        'createdAt': now,
      },
    );
    await batch.commit();
  }

  Future<void> recordSearch(String query, {int resultCount = 0}) async {
    final uid = _uid;
    final normalized = _normalize(query);
    if (uid == null || normalized.length < 2) return;

    final ref = _db.collection('users').doc(uid).collection('searchHistory').doc(_safeKey(normalized));
    await ref.set({
      'query': query.trim(),
      'normalizedQuery': normalized,
      'searchCount': FieldValue.increment(1),
      'lastResultCount': resultCount,
      'searchedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> createNoResultAlert(String query) async {
    final uid = _uid;
    final normalized = _normalize(query);
    if (uid == null) {
      throw StateError('Please sign in to create an availability alert.');
    }
    if (normalized.length < 2) {
      throw ArgumentError('Enter a valid product search.');
    }

    await _db.collection('users').doc(uid).collection('availabilityAlerts').doc(_safeKey(normalized)).set({
      'query': query.trim(),
      'normalizedQuery': normalized,
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<PersonalizationProfile> loadProfile() async {
    final ref = _profileRef;
    if (ref == null) return const PersonalizationProfile.empty();
    final snap = await ref.get();
    return PersonalizationProfile.fromMap(snap.data());
  }

  Future<List<String>> loadRecentProductIds({int limit = 30}) async {
    final uid = _uid;
    if (uid == null) return const [];
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('recentViews')
        .orderBy('viewedAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map((doc) => doc.id).toList();
  }

  Future<List<String>> loadSearchHistory({int limit = 8}) async {
    final uid = _uid;
    if (uid == null) return const [];
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('searchHistory')
        .orderBy('searchedAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs
        .map((doc) => doc.data()['query']?.toString().trim() ?? '')
        .where((value) => value.isNotEmpty)
        .toList();
  }

  double personalizedScore(ProductModel product, PersonalizationProfile profile) {
    var score = 0.0;
    final categoryId = product.categoryId?.trim();
    if (categoryId != null && categoryId.isNotEmpty) {
      score += (profile.categoryScores[categoryId] ?? 0) * 4.0;
    }

    final brand = _safeKey(_brandOf(product));
    if (brand.isNotEmpty) {
      score += (profile.brandScores[brand] ?? 0) * 2.5;
    }

    score += (profile.priceBandScores[_priceBand(_sellingPrice(product))] ?? 0) * 1.5;

    final attributes = product.generalAttributes ?? const <String, dynamic>{};
    final views = _number(attributes['viewCount']);
    final wishlists = _number(attributes['wishlistCount']);
    final enquiries = _number(attributes['enquiryCount']);
    score += math.log(1 + views) * 1.5;
    score += math.log(1 + wishlists) * 4;
    score += math.log(1 + enquiries) * 6;

    if (product.isPremium) score += 4;
    if (attributes['inStock'] == true) score += 8;
    return score;
  }

  static int _eventWeight(String event) {
    switch (event) {
      case 'enquiry':
        return 40;
      case 'wishlist':
        return 20;
      case 'view':
        return 5;
      default:
        return 1;
    }
  }

  static String _brandOf(ProductModel product) {
    final general = product.generalAttributes ?? const <String, dynamic>{};
    final specific = product.categorySpecificAttributes ?? const <String, dynamic>{};
    return (general['brand'] ?? specific['brand'] ?? '').toString().trim().toLowerCase();
  }

  static double _sellingPrice(ProductModel product) =>
      _number(product.generalAttributes?['sellingPrice']);

  static String _priceBand(double price) {
    if (price < 500) return 'under_500';
    if (price < 2000) return '500_1999';
    if (price < 10000) return '2000_9999';
    if (price < 50000) return '10000_49999';
    return '50000_plus';
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  static String _safeKey(String value) =>
      _normalize(value).replaceAll(' ', '_').substring(0, math.min(80, _normalize(value).replaceAll(' ', '_').length));

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class PersonalizationProfile {
  final Map<String, double> categoryScores;
  final Map<String, double> brandScores;
  final Map<String, double> priceBandScores;

  const PersonalizationProfile({
    required this.categoryScores,
    required this.brandScores,
    required this.priceBandScores,
  });

  const PersonalizationProfile.empty()
      : categoryScores = const {},
        brandScores = const {},
        priceBandScores = const {};

  factory PersonalizationProfile.fromMap(Map<String, dynamic>? map) {
    return PersonalizationProfile(
      categoryScores: _doubleMap(map?['categoryScores']),
      brandScores: _doubleMap(map?['brandScores']),
      priceBandScores: _doubleMap(map?['priceBandScores']),
    );
  }

  bool get hasSignals =>
      categoryScores.isNotEmpty || brandScores.isNotEmpty || priceBandScores.isNotEmpty;

  static Map<String, double> _doubleMap(dynamic value) {
    if (value is! Map) return const {};
    return value.map((key, item) => MapEntry(
          key.toString(),
          item is num ? item.toDouble() : double.tryParse(item.toString()) ?? 0,
        ));
  }
}
