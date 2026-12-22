import 'dart:async';

/// Wait for stable text, but clear immediately and ignore selection changes.
class DiscoveryInput {
  DiscoveryInput(this.publish);
  final void Function(String) publish;
  Timer? _timer;
  String _text = '';
  bool _closed = false;
  bool get pending => _timer != null;
  void change(String raw, {bool submit = false}) {
    if (_closed) return;
    final value = raw.trim();
    if (_text == value && !submit) return;
    _text = value;
    _timer?.cancel();
    _timer = null;
    if (value.isEmpty || submit) {
      publish(value);
    } else {
      _timer = Timer(const Duration(milliseconds: 350), () {
        _timer = null;
        publish(value);
      });
    }
  }

  void dispose() {
    _closed = true;
    _timer?.cancel();
    _timer = null;
  }
}

/// Keep page cursors fair across shops and avoid retry loops on errors.
class DiscoveryRound {
  final seen = <String>{};
  List<String> take(Iterable<String> ids, int limit) {
    final batch = ids.where((id) => !seen.contains(id)).take(limit).toList();
    seen.addAll(batch);
    return batch;
  }
}

/// A feed refresh resets this index. For each shop and current query only
/// newly appended products need scoring. Keep just the top preview entries.
class DiscoveryRanking<T> {
  DiscoveryRanking(this.limit);
  final int limit;
  String? _query;
  final _byShop = <String, ({int size, List<(T, double)> top})>{};
  void reset() {
    _query = null;
    _byShop.clear();
  }

  void invalidate(String shop) => _byShop.remove(shop);
  double score(
    String shop,
    String query,
    List<T> products,
    double Function(T) scoreOf,
  ) {
    if (query != _query) {
      reset();
      _query = query;
    }
    final previous = _byShop[shop];
    final append = previous != null && previous.size <= products.length;
    final top = append ? previous.top : <(T, double)>[];
    for (int i = append ? previous.size : 0; i < products.length; i++) {
      final item = products[i];
      final score = scoreOf(item);
      if (score <= 0) continue;
      final index = top.indexWhere((e) => score > e.$2);
      if (index < 0 && top.length == limit) continue;
      top.insert(index < 0 ? top.length : index, (item, score));
      if (top.length > limit) top.removeLast();
    }
    _byShop[shop] = (size: products.length, top: top);
    return top.isEmpty ? 0 : top.first.$2;
  }

  List<T> results(String shop, String query) {
    if (_query != query) return <T>[];
    return _byShop[shop]?.top.map((e) => e.$1).toList(growable: false) ?? <T>[];
  }
}
