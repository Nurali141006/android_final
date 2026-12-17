import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:narxoz_courier/models/customer.dart';
import 'package:narxoz_courier/models/delivery.dart';
import 'package:narxoz_courier/models/delivery_order.dart';
import 'package:narxoz_courier/models/order_item.dart';
import 'package:narxoz_courier/models/order_promotion.dart';
import 'package:narxoz_courier/models/store_catalog.dart';
import 'package:narxoz_courier/utils/delivery_zone.dart';

final _cart = {
  'id': 7,
  'userId': 3,
  'products': [
    {'id': 83, 'title': 'Old title', 'price': 1, 'quantity': 2},
    {'id': 101, 'title': 'Phone', 'price': 900, 'quantity': 1},
  ],
  'total': 209.5,
  'discountedTotal': 190.25,
};

/// Two store products (one price is an int) and one the store does not sell.
final _catalog = StoreCatalog.fromJson(const [
  {'id': 83, 'title': 'Shirt', 'price': 100, 'category': 'mens-shirts', 'thumbnail': 't.png'},
  {'id': 90, 'title': 'Shoes', 'price': 9.5, 'category': 'mens-shoes'},
  {'id': 101, 'title': 'Phone', 'price': 900, 'category': 'smartphones'},
]);

OrderItem _item(int id, double price, int quantity) => OrderItem(
      id: id,
      title: 'Item $id',
      price: price,
      quantity: quantity,
      thumbnail: '',
    );

const _customer = Customer(
  id: 3,
  firstName: 'Emily',
  lastName: 'Johnson',
  phone: '+81 965-431-3024',
  image: '',
);

void main() {
  group('DeliveryZone', () {
    test('places every order 1–9 km from pickup, the same way every time', () {
      for (var id = 1; id <= 200; id++) {
        final p = DeliveryZone.placeCustomer(id);
        final d = DeliveryZone.distanceKm(DeliveryZone.pickup, p);
        expect(d, inInclusiveRange(0.9, 9.1), reason: 'order $id');
        expect(DeliveryZone.placeCustomer(id), p);
        expect(DeliveryZone.addressFor(id), DeliveryZone.addressFor(id));
      }
    });

    test('fee grows with distance and is rounded to 10 cents', () {
      expect(DeliveryZone.feeFor(0), 2.5);
      expect(DeliveryZone.feeFor(5), 5.5);
      expect(DeliveryZone.feeFor(1.234), 3.2);
    });

    test('far away GPS is outside the city', () {
      expect(DeliveryZone.isInCity(DeliveryZone.pickup), isTrue);
      expect(DeliveryZone.isInCity(DeliveryZone.placeCustomer(1)), isTrue);
      // Android emulator default position (California).
      expect(DeliveryZone.isInCity(const LatLng(37.42, -122.08)), isFalse);
    });
  });

  group('DeliveryOrder', () {
    test('fromApi joins a cart with its customer (int prices are fine)', () {
      final order = DeliveryOrder.fromApi(_cart, _customer, _catalog);
      expect(order.id, 7);
      expect(order.customer.fullName, 'Emily Johnson');
      expect(order.customer.initials, 'EJ');
      expect(order.items, hasLength(2));
      expect(order.items.first.price, 100.0);
      expect(order.items.last.thumbnail, '');
      expect(order.itemCount, 3);
      // Store prices are used, not the ones in the cart.
      expect(order.total, 209.5);
      expect(order.discount, 0);
      expect(order.address, endsWith('Алматы'));
      expect(order.fee, DeliveryZone.feeFor(order.distanceKm));
    });

    test('survives a JSON round trip', () {
      final order = DeliveryOrder.fromApi(_cart, _customer, _catalog);
      final copy = DeliveryOrder.fromJson(order.toJson());
      expect(copy.id, order.id);
      expect(copy.location, order.location);
      expect(copy.customer.phone, _customer.phone);
      expect(copy.items.first.title, 'Shirt');
      expect(copy.items.first.category, 'mens-shirts');
      expect(copy.fee, order.fee);
    });
  });

  group('StoreCatalog', () {
    test('keeps clothes, replaces everything else the same way every time', () {
      final lines = [
        {'id': 83, 'quantity': 1},
        {'id': 101, 'quantity': 1}, // a phone: the store does not sell it
      ];
      final items = _catalog.itemsFor(lines);
      expect(items.map((e) => e.title), ['Shirt', 'Shoes']);
      expect(_catalog.itemsFor(lines).map((e) => e.id), items.map((e) => e.id));
    });

    test('merges lines that became the same product', () {
      final items = _catalog.itemsFor([
        {'id': 83, 'quantity': 2},
        {'id': 100, 'quantity': 3}, // 100 % 2 -> Shirt
      ]);
      expect(items.single.quantity, 5);
    });
  });

  group('OrderPromotion', () {
    test('4 units: nothing is free', () {
      expect(OrderPromotion.apply([_item(1, 10, 4)]).single.freeUnits, 0);
    });

    test('5 units: the cheapest one is free', () {
      final items = OrderPromotion.apply([_item(1, 50, 3), _item(2, 10, 2)]);
      expect(items.map((e) => e.freeUnits), [0, 1]);
      expect(items.last.total, 10);
    });

    test('10 units: two free, taken from several products if needed', () {
      final items = OrderPromotion.apply([_item(1, 50, 9), _item(2, 10, 1)]);
      expect(items.map((e) => e.freeUnits), [1, 1]);
      expect(items.fold(0.0, (s, e) => s + e.discount), 60);
    });
  });

  group('Delivery', () {
    test('steps go accepted -> picked up -> at customer -> delivered', () {
      expect(DeliveryStatus.accepted.next, DeliveryStatus.pickedUp);
      expect(DeliveryStatus.arrived.next, DeliveryStatus.delivered);
      expect(DeliveryStatus.delivered.next, isNull);
      expect(DeliveryStatus.delivered.progress, 1.0);
    });

    test('survives a JSON round trip; broken data does not crash', () {
      final at = DateTime(2026, 12, 15, 10, 30);
      final d = Delivery(
        order: DeliveryOrder.fromApi(_cart, _customer, _catalog),
        courier: 'emilys',
        status: DeliveryStatus.pickedUp,
        times: {DeliveryStatus.accepted: at},
        photoPath: '/photo.jpg',
      );
      final copy = Delivery.fromJson(d.toJson());
      expect(copy.status, DeliveryStatus.pickedUp);
      expect(copy.acceptedAt, at);
      expect(copy.photoPath, '/photo.jpg');

      final broken = Delivery.fromJson({'status': 'nonsense', 'times': {'x': 'y'}});
      expect(broken.status, DeliveryStatus.accepted);
    });
  });
}
