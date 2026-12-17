import 'order_item.dart';

/// The store's "Buy 5 — Pay for 4" promotion, same rules as in the shop app:
/// for every [unitsPerFreeItem] units in an order the cheapest one is free.
abstract final class OrderPromotion {
  static const int unitsPerFreeItem = 5;

  /// Returns [items] with [OrderItem.freeUnits] filled in.
  static List<OrderItem> apply(List<OrderItem> items) {
    final units = items.fold(0, (sum, e) => sum + e.quantity);
    var left = units ~/ unitsPerFreeItem;
    final free = <int, int>{};
    final cheapestFirst = [...items]..sort((a, b) => a.price.compareTo(b.price));
    for (final item in cheapestFirst) {
      if (left == 0) break;
      final n = left < item.quantity ? left : item.quantity;
      free[item.id] = n;
      left -= n;
    }
    return [
      for (final item in items) item.copyWith(freeUnits: free[item.id] ?? 0),
    ];
  }
}
