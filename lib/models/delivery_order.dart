import 'package:latlong2/latlong.dart';

import '../utils/delivery_zone.dart';
import 'customer.dart';
import 'order_item.dart';
import 'order_promotion.dart';
import 'store_catalog.dart';

/// A Clothing Store order waiting to be delivered: a DummyJSON cart filled
/// with store products and joined with its user, plus the delivery location,
/// distance and courier fee.
class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.customer,
    required this.items,
    required this.total,
    required this.address,
    required this.location,
  });

  /// Builds an order from a `/carts` entry, the cart owner and the store
  /// catalog (titles, prices and the promotion are the same as in the shop).
  factory DeliveryOrder.fromApi(
    Map<String, dynamic> cart,
    Customer customer,
    StoreCatalog catalog,
  ) {
    final id = (cart['id'] as num?)?.toInt() ?? 0;
    final items = OrderPromotion.apply(
      catalog.itemsFor(cart['products'] as List<dynamic>? ?? const []),
    );
    return DeliveryOrder(
      id: id,
      customer: customer,
      items: items,
      // What the customer actually pays (after the promotion).
      total: items.fold(0, (sum, e) => sum + e.total),
      address: DeliveryZone.addressFor(id),
      location: DeliveryZone.placeCustomer(id),
    );
  }

  final int id;
  final Customer customer;
  final List<OrderItem> items;
  final double total;
  final String address;
  final LatLng location;

  int get itemCount => items.fold(0, (sum, e) => sum + e.quantity);

  /// Saved by the "Buy 5 — Pay for 4" promotion.
  double get discount => items.fold(0, (sum, e) => sum + e.discount);

  /// Distance from the pickup point to the customer.
  double get distanceKm => DeliveryZone.distanceKm(DeliveryZone.pickup, location);

  double get fee => DeliveryZone.feeFor(distanceKm);

  int get etaMinutes => DeliveryZone.etaMinutes(distanceKm);

  /// Saved snapshot (history must survive even if the API changes).
  factory DeliveryOrder.fromJson(Map<String, dynamic> json) => DeliveryOrder(
        id: (json['id'] as num?)?.toInt() ?? 0,
        customer: Customer.fromJson(
          json['customer'] as Map<String, dynamic>? ?? const {},
        ),
        items: (json['items'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(OrderItem.fromJson)
            .toList(growable: false),
        total: (json['total'] as num? ?? 0).toDouble(),
        address: json['address'] as String? ?? '',
        location: LatLng(
          (json['lat'] as num? ?? DeliveryZone.pickup.latitude).toDouble(),
          (json['lng'] as num? ?? DeliveryZone.pickup.longitude).toDouble(),
        ),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'customer': customer.toJson(),
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'address': address,
        'lat': location.latitude,
        'lng': location.longitude,
      };
}
