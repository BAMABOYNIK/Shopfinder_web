import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product_model.dart';

typedef ProductBatch = ({List<ProductModel> items, Object? cursor, bool end});
typedef ShopCounts = ({int total, int inStock});

class _LegacyDates implements Exception {}

class ShopCatalogue {
  ShopCatalogue(this.read, this.highlights, this.counts);
  final Future<ProductBatch> Function(Object? cursor, int limit) read;
  final Future<List<ProductModel>> Function() highlights;
  final Future<ShopCounts> Function() counts;
  static const pageSize = 10;
  static const categories = ['newInArea', 'recommended', 'trending', 'premium'];
  final _items = <String, ProductModel>{};
  final _featured = <String, ProductModel>{};
  Object? _cursor;
  bool _end = false;
  bool _prepared = false;
  bool cancelled = false;
  int _shown = 0;
  ShopCounts? _counts;
  Future<void>? _running;
  List<ProductModel> get items => _items.values.take(_shown).toList();
  bool get more => !_end || _shown < _items.length;
  ShopCounts? get summary => _end
      ? (
          total: _items.length,
          inStock: _items.values
              .where((p) => p.generalAttributes?['inStock'] == true)
              .length,
        )
      : _counts;
  List<ProductModel> get featured {
    if (_end) return _items.values.where(isFeatured).toList();
    return _featured.values.toList();
  }

  static bool isFeatured(ProductModel p) =>
      p.categories?.any(categories.contains) ?? false;

  Future<void> next({bool scanning = false}) =>
      _running ??= _advance(scanning).whenComplete(() => _running = null);

  Future<void> _advance(bool scanning) async {
    final goal = _shown + (scanning ? 80 : pageSize);
    while (!cancelled && !_end && _items.length <= goal) {
      // Keep requests bounded even when many consecutive rows are soft-deleted.
      final wanted = goal + 1 - _items.length;
      final batch = await read(_cursor, wanted < 8 ? 8 : wanted);
      if (cancelled) return;
      if (!batch.end && (batch.cursor == null || batch.cursor == _cursor)) {
        throw StateError('Catalogue cursor did not advance');
      }
      for (final p in batch.items) {
        if (p.isDeleted != true) _items[p.productId] = p;
      }
      _cursor = batch.cursor;
      _end = batch.end;
    }
    if (cancelled) return;
    final previous = _shown;
    _shown = goal.clamp(0, _items.length);
    if (!_prepared && !_end) {
      _prepared = true;
      // Older deployments may lack a category index. In that case, finish
      // the same cursor rather than hiding older featured products.
      try {
        final results = await Future.wait<Object>([highlights(), counts()]);
        if (cancelled) return;
        for (final p in results.first as List<ProductModel>) {
          if (p.isDeleted != true && isFeatured(p)) _featured[p.productId] = p;
        }
        _counts = results.last as ShopCounts;
      } on _LegacyDates {
        _fallback = true;
      } on FirebaseException catch (e) {
        if (e.code != 'failed-precondition' && e.code != 'unimplemented') {
          _shown = previous;
          _prepared = false;
          rethrow;
        }
        _fallback = true;
      } catch (_) {
        _shown = previous;
        _prepared = false;
        rethrow;
      }
    }
  }

  bool _fallback = false;
  bool get needsFullScan => _fallback && more;

  factory ShopCatalogue.firestore(String shopId) {
    final shop = FirebaseFirestore.instance
        .collection('products')
        .where('shopId', isEqualTo: shopId);
    final ordered = shop.orderBy('createdAt', descending: true);
    ProductModel decode(QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
        ProductModel.fromMap({...doc.data(), 'productId': doc.id});
    Future<int> count(Query<Map<String, dynamic>> query) async =>
        (await query.count().get()).count!;
    return ShopCatalogue(
      (cursor, limit) async {
        final query = cursor == null
            ? ordered
            : ordered.startAfterDocument(cursor as DocumentSnapshot);
        final docs = (await query.limit(limit).get()).docs;
        return (
          items: docs.map(decode).toList(),
          cursor: docs.lastOrNull,
          end: docs.length < limit,
        );
      },
      () async {
        final docs =
            (await shop.where('categories', arrayContainsAny: categories).get())
                .docs
                .where((doc) => doc.data().containsKey('createdAt'))
                .toList();
        docs.sort((a, b) {
          final x = a.data()['createdAt'], y = b.data()['createdAt'];
          final cmp = x is Timestamp && y is Timestamp ? y.compareTo(x) : 0;
          return cmp != 0 ? cmp : b.id.compareTo(a.id);
        });
        return docs.map(decode).toList();
      },
      () async {
        // Subtract soft deletes so legacy products without is_deleted remain visible.
        final deleted = shop.where('is_deleted', isEqualTo: true);
        final stock = shop.where('generalAttributes.inStock', isEqualTo: true);
        final n = await Future.wait([
          count(ordered),
          count(deleted),
          count(stock),
          count(shop),
        ]);
        // orderBy excludes rows without createdAt. Don't mix scopes in older shops.
        if (n[0] != n[3]) throw _LegacyDates();
        final removedStock = n[1] == 0
            ? 0
            : await count(stock.where('is_deleted', isEqualTo: true));
        final total = (n[0] - n[1]).clamp(0, n[0]);
        return (total: total, inStock: (n[2] - removedStock).clamp(0, total));
      },
    );
  }
}
