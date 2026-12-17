import 'package:flutter_test/flutter_test.dart';
import 'package:narxoz_courier/models/customer.dart';
import 'package:narxoz_courier/models/delivery.dart';
import 'package:narxoz_courier/models/delivery_order.dart';
import 'package:narxoz_courier/models/store_catalog.dart';
import 'package:narxoz_courier/providers/deliveries_provider.dart';
import 'package:narxoz_courier/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

DeliveryOrder _order(int id) => DeliveryOrder.fromApi(
      {'id': id, 'userId': id, 'products': const [], 'discountedTotal': 10},
      Customer.unknown(id),
      StoreCatalog(const []),
    );

Future<DeliveriesProvider> _provider() async {
  final prefs = await SharedPreferences.getInstance();
  return DeliveriesProvider(StorageService(prefs))..courier = 'emilys';
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('cannot accept off shift, twice, or more than the limit', () async {
    final p = await _provider();
    expect(p.accept(_order(1), onShift: false), AcceptError.offShift);
    expect(p.accept(_order(1), onShift: true), isNull);
    expect(p.accept(_order(1), onShift: true), AcceptError.taken);
    expect(p.accept(_order(2), onShift: true), isNull);
    expect(p.accept(_order(3), onShift: true), isNull);
    expect(p.accept(_order(4), onShift: true), AcceptError.tooMany);
    expect(p.activeCount, DeliveriesProvider.maxActive);
  });

  test('full delivery moves to history and counts as earnings', () async {
    final p = await _provider();
    final order = _order(5);
    p.accept(order, onShift: true);
    p.advance(5);
    expect(p.byId(5)!.status, DeliveryStatus.pickedUp);
    // Picked-up orders can no longer be given back.
    expect(p.release(5), isFalse);
    p.advance(5);
    p.setPhoto(5, '/tmp/photo.jpg');
    p.advance(5);

    final d = p.byId(5)!;
    expect(d.status, DeliveryStatus.delivered);
    expect(d.photoPath, '/tmp/photo.jpg');
    expect(d.times.keys, DeliveryStatus.values);
    expect(p.active, isEmpty);
    expect(p.history, hasLength(1));
    expect(p.earnedToday(), order.fee);
    expect(p.earnedThisWeek(), order.fee);
    expect(p.earnedTotal, order.fee);
  });

  test('release gives an accepted order back', () async {
    final p = await _provider();
    p.accept(_order(6), onShift: true);
    expect(p.release(6), isTrue);
    expect(p.isTaken(6), isFalse);
  });

  test('deliveries are saved and belong to their courier', () async {
    final p = await _provider();
    p.accept(_order(7), onShift: true);

    final restored = await _provider();
    expect(restored.byId(7), isNotNull);

    restored.courier = 'michaelw';
    expect(restored.byId(7), isNull);
    expect(restored.active, isEmpty);
    // Still taken: another courier on this device cannot take it too.
    expect(restored.accept(_order(7), onShift: true), AcceptError.taken);
  });
}
