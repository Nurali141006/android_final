/// One product line of an order.
class OrderItem {
  const OrderItem({
    required this.id,
    required this.title,
    required this.price,
    required this.quantity,
    required this.thumbnail,
    this.category = '',
    this.freeUnits = 0,
  });

  /// Product id, the same as in the shop app.
  final int id;
  final String title;
  final double price;
  final int quantity;
  final String thumbnail;

  /// DummyJSON category, e.g. `mens-shirts`.
  final String category;

  /// How many of [quantity] are free by the "Buy 5 — Pay for 4" promotion.
  final int freeUnits;

  /// Price without the promotion.
  double get fullPrice => price * quantity;

  double get discount => price * freeUnits;

  /// What the customer pays for this line.
  double get total => fullPrice - discount;

  OrderItem copyWith({int? quantity, int? freeUnits}) => OrderItem(
        id: id,
        title: title,
        price: price,
        quantity: quantity ?? this.quantity,
        thumbnail: thumbnail,
        category: category,
        freeUnits: freeUnits ?? this.freeUnits,
      );

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? 'Товар',
        price: (json['price'] as num? ?? 0).toDouble(),
        quantity: (json['quantity'] as num? ?? 1).toInt(),
        thumbnail: json['thumbnail'] as String? ?? '',
        category: json['category'] as String? ?? '',
        freeUnits: (json['freeUnits'] as num? ?? 0).toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'price': price,
        'quantity': quantity,
        'thumbnail': thumbnail,
        'category': category,
        'freeUnits': freeUnits,
      };
}
