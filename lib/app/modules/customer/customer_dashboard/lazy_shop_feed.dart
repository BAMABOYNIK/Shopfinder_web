import 'package:flutter/material.dart';

import '../../../data/models/shop_model.dart';

/// Mount only nearby shop rows, including their carousel timers and images.
/// The header holds the category strip and location controls.
class LazyShopFeed extends StatelessWidget {
  const LazyShopFeed({
    super.key,
    required this.shops,
    required this.header,
    required this.footer,
    required this.card,
  });
  final List<ShopModel> shops;
  final Widget header, footer;
  final Widget Function(ShopModel) card;
  @override
  Widget build(BuildContext context) {
    final positions = <String, int>{
      for (int i = 0; i < shops.length; i++) shops[i].shopId: i + 1,
    };
    return ListView.builder(
      itemCount: shops.length + 2,
      addAutomaticKeepAlives: false,
      findChildIndexCallback: (key) =>
          key is ValueKey<String> ? positions[key.value] : null,
      itemBuilder: (context, index) {
        if (index == 0) return header;
        if (index == shops.length + 1) return footer;
        final shop = shops[index - 1];
        return KeyedSubtree(key: ValueKey(shop.shopId), child: card(shop));
      },
    );
  }
}
