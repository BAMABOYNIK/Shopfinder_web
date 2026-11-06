/// Client-side page window for the customer dashboard shop cards.
/// Filtering and sorting are completed before applying this window.
class ShopFeedPagination {
  static const int pageSize = 20;

  static List<T> visible<T>(Iterable<T> shops, int limit) =>
      shops.take(limit < 0 ? 0 : limit).toList(growable: false);
}
