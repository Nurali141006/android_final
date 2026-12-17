import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:narxoz_courier/providers/orders_provider.dart';
import 'package:narxoz_courier/services/api_service.dart';

ApiService _api(int carts) => ApiService(
      client: MockClient((r) async {
        if (r.url.path.endsWith('/carts')) {
          return http.Response(
            jsonEncode({
              'carts': [
                for (var i = 1; i <= carts; i++)
                  {'id': i, 'userId': i, 'products': const [], 'total': 1},
              ],
            }),
            200,
          );
        }
        if (r.url.path.endsWith('/products')) {
          return http.Response(
            jsonEncode({
              'products': [
                {'id': 83, 'title': 'Shirt', 'price': 20, 'category': 'mens-shirts'},
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'users': const []}), 200);
      }),
    );

void main() {
  test('shows the first orders, then releases the rest one by one', () async {
    final p = OrdersProvider(_api(OrdersProvider.initialVisible + 2));
    expect(p.releaseNext(), isNull); // nothing before loading
    await p.load();
    expect(p.orders, hasLength(OrdersProvider.initialVisible));

    final first = p.releaseNext()!;
    expect(first.id, OrdersProvider.initialVisible + 1);
    expect(p.isNew(first.id), isTrue);
    p.markSeen(first.id);
    expect(p.isNew(first.id), isFalse);

    expect(p.releaseNext(), isNotNull);
    expect(p.releaseNext(), isNull); // pool is empty
    expect(p.orders, hasLength(OrdersProvider.initialVisible + 2));

    // Pull-to-refresh keeps the orders that already arrived.
    await p.load();
    expect(p.orders, hasLength(OrdersProvider.initialVisible + 2));
  });

  test('fewer orders than the first batch are all shown', () async {
    final p = OrdersProvider(_api(3));
    await p.load();
    expect(p.orders, hasLength(3));
    expect(p.releaseNext(), isNull);
  });
}
