import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/models/shop_model.dart';

/// Share work within one dashboard. Clearing also detaches unfinished requests.
class HomeReads<K, V> {
  HomeReads(this.capacity, {required this.ttl, DateTime Function()? clock})
    : now = clock ?? DateTime.now;
  static const shopLifetime = Duration(minutes: 5);
  static const previewLifetime = Duration(minutes: 3);
  final Duration ttl;
  final int capacity;
  final DateTime Function() now;
  final _values = <K, ({DateTime expires, V value})>{};
  final _pending = <K, Future<V>>{};
  void clear() {
    _values.clear();
    _pending.clear();
  }

  Future<V> read(
    K key,
    Future<V> Function() fetch, {
    Future<V> Function(V)? validate,
    bool Function(V)? keep,
  }) {
    final running = _pending[key];
    if (running != null) return running;
    final time = now();
    _values.removeWhere((_, v) => !v.expires.isAfter(time));
    final entry = _values[key];
    if (entry != null && validate == null) return Future.value(entry.value);
    late Future<V> work;
    work = Future<V>.sync(
          () => entry == null ? fetch() : validate!(entry.value),
        )
        .then((v) {
          if (identical(_pending[key], work)) {
            if (keep != null && !keep(v)) {
              _values.remove(key);
            } else if (entry == null) {
              if (_values.length >= capacity)
                _values.remove(_values.keys.first);
              _values[key] = (expires: now().add(ttl), value: v);
            }
          }
          return v;
        })
        .whenComplete(() {
          if (identical(_pending[key], work)) _pending.remove(key);
        });
    _pending[key] = work;
    return work;
  }
}

List<ShopModel> homeCategoryMatches(
  List<ShopModel> shops,
  List<String> ids,
  DateTime time,
) {
  final wanted = ids.map((id) => id.trim()).toSet();
  return shops
      .where(
        (s) =>
            s.isDeleted != true &&
            s.hasActiveRechargeAt(time) &&
            (wanted.isEmpty ||
                (s.shopCategories ?? const []).any(
                  (c) =>
                      c is Map &&
                      wanted.contains(c['categoryId']?.toString().trim()),
                )),
      )
      .toList();
}

/// Rebuilds of the app bar keep the same subscription. Changing accounts
/// resets the StreamBuilder so its previous count is never reused.
class HomeUnread extends StatefulWidget {
  const HomeUnread({
    super.key,
    required this.initial,
    required this.accounts,
    required this.watch,
    required this.builder,
  });
  final String? initial;
  final Stream<String?> Function() accounts;
  final Stream<int> Function(String?) watch;
  final AsyncWidgetBuilder<int> builder;
  @override
  State<HomeUnread> createState() => _HomeUnreadState();
}

class _HomeUnreadState extends State<HomeUnread> {
  late final Stream<String?> accounts = widget.accounts().distinct();
  String? user;
  Stream<int>? counts;
  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
    stream: accounts,
    initialData: widget.initial,
    builder: (_, auth) {
      final uid = auth.hasError ? null : auth.data;
      if (counts == null || uid != user) {
        user = uid;
        counts = widget.watch(uid);
      }
      return StreamBuilder<int>(
        key: ValueKey(uid),
        stream: counts,
        initialData: 0,
        builder: widget.builder,
      );
    },
  );
}
