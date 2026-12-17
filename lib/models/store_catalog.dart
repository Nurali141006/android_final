import 'order_item.dart';

/// The clothes sold in Clothing Store (the shop app), by product id.
///
/// The store sells only [clothingCategories] of DummyJSON, while the `/carts`
/// endpoint contains products of every category (phones, food, ...).
/// [itemsFor] turns such a cart into an order the store could really get.
class StoreCatalog {
  StoreCatalog(Iterable<OrderItem> products)
      : _products = products.toList(growable: false)
          ..sort((a, b) => a.id.compareTo(b.id));

  /// Same list as in the shop app.
  static const List<String> clothingCategories = [
    'mens-shirts',
    'tops',
    'womens-dresses',
    'mens-shoes',
    'womens-shoes',
    'womens-bags',
  ];

  /// Parses the `products` list of GET /products, keeping only clothes.
  factory StoreCatalog.fromJson(List<dynamic> json) => StoreCatalog(
        json
            .whereType<Map<String, dynamic>>()
            .map(OrderItem.fromJson)
            .where((p) => clothingCategories.contains(p.category)),
      );

  final List<OrderItem> _products;

  bool get isEmpty => _products.isEmpty;

  /// Store product for a cart line: the product itself when the store sells
  /// it, otherwise a replacement that is always the same for the same id.
  OrderItem _productFor(int id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return _products[id % _products.length];
  }

  /// Order lines for a cart, with store titles and prices.
  /// Lines that became the same product are merged.
  List<OrderItem> itemsFor(List<dynamic> cartLines) {
    if (_products.isEmpty) return const [];
    final quantities = <int, int>{};
    final products = <int, OrderItem>{};
    for (final line in cartLines.whereType<Map<String, dynamic>>()) {
      final product = _productFor((line['id'] as num?)?.toInt() ?? 0);
      final quantity = (line['quantity'] as num? ?? 1).toInt();
      products[product.id] = product;
      quantities.update(product.id, (q) => q + quantity, ifAbsent: () => quantity);
    }
    return [
      for (final p in products.values) p.copyWith(quantity: quantities[p.id]),
    ];
  }
}
