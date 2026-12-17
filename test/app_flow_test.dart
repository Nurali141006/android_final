import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:narxoz_courier/main.dart';
import 'package:narxoz_courier/models/delivery_order.dart';
import 'package:narxoz_courier/providers/auth_provider.dart';
import 'package:narxoz_courier/screens/delivery_screen.dart';
import 'package:narxoz_courier/screens/order_detail_screen.dart';
import 'package:narxoz_courier/services/api_service.dart';
import 'package:narxoz_courier/services/location_service.dart';
import 'package:narxoz_courier/services/notification_service.dart';
import 'package:narxoz_courier/services/photo_service.dart';
import 'package:narxoz_courier/services/storage_service.dart';
import 'package:narxoz_courier/utils/delivery_zone.dart';
import 'package:narxoz_courier/widgets/delivery_map.dart';
import 'package:narxoz_courier/widgets/order_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _name(int id) => 'Customer$id';

/// Number of orders the fake API returns.
var _cartCount = 4;

String _cartsJson() => jsonEncode({
  'carts': [
    for (var id = 1; id <= _cartCount; id++)
      {
        'id': id,
        'userId': id,
        'products': [
          {
            'id': id,
            'title': 'Product $id with a very long title that must ellipsize',
            'price': id * 10, // int on purpose
            'quantity': 6, // one is free by the promotion
            'thumbnail': 'https://example.com/$id.png',
          },
        ],
        'total': id * 20,
        'discountedTotal': id * 18,
      },
  ],
});

String _usersJson() => jsonEncode({
  'users': [
    for (var id = 1; id <= _cartCount; id++)
      {
        'id': id,
        'firstName': _name(id),
        'lastName': 'Longlastname',
        'phone': '+7 700 000 00 0$id',
        'image': 'https://example.com/u$id.png',
      },
  ],
});

String _productsJson() => jsonEncode({
  'products': [
    for (var id = 1; id <= _cartCount; id++)
      {
        'id': id,
        'title': 'Product $id with a very long title that must ellipsize',
        'price': id * 10, // int on purpose
        'category': 'womens-shoes',
        'thumbnail': 'https://example.com/$id.png',
      },
  ],
});

/// Fake DummyJSON: login, carts, users and products.
http.Response _fakeBackend(http.Request request) {
  final path = request.url.path;
  if (path.endsWith('/auth/login')) {
    return http.Response(jsonEncode({'accessToken': 'test-token-1234567890'}), 200);
  }
  if (path.endsWith('/carts')) return http.Response(_cartsJson(), 200);
  if (path.endsWith('/products')) return http.Response(_productsJson(), 200);
  if (path.endsWith('/users')) return http.Response(_usersJson(), 200);
  return http.Response('not found', 404);
}

class _FakeLocation implements LocationService {
  @override
  Future<LocationResult> current() async => const LocationResult(
        LocationStatus.ready,
        LatLng(43.2400, 76.8900), // near the pickup point
      );
}

class _FakePhotos implements PhotoService {
  @override
  Future<String?> takePhoto(int orderId) async => null; // courier cancelled
}

class _FakeNotifications implements NotificationService {
  final shown = <DeliveryOrder>[];
  final taps = StreamController<int>.broadcast();
  var permissionAsked = 0;

  @override
  Future<bool> requestPermission() async {
    permissionAsked++;
    return true;
  }

  @override
  Future<void> showNewOrder(DeliveryOrder order) async => shown.add(order);

  @override
  Stream<int> get openedOrders => taps.stream;

  @override
  int? takeLaunchOrderId() => null;
}

Future<void> _pumpApp(
  WidgetTester tester,
  http.Client client, {
  NotificationService? notifications,
  Duration? newOrderEvery,
}) async {
  DeliveryMap.tilesEnabled = false; // no network tiles in tests
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  final storage = StorageService(await SharedPreferences.getInstance());
  final api = ApiService(client: client);
  await tester.pumpWidget(CourierApp(
    storage: storage,
    api: api,
    auth: AuthProvider(api, storage),
    location: _FakeLocation(),
    photos: _FakePhotos(),
    notifications: notifications ?? _FakeNotifications(),
    newOrderEvery: newOrderEvery,
  ));
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.pumpAndSettle();
  expect(find.text('Clothing Courier'), findsOneWidget);
  await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
  await tester.pumpAndSettle();
}

Future<void> _dismissSnackBars(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => _cartCount = 4);

  // Small phone (iPhone SE 1st gen) and a tablet: any RenderFlex overflow
  // would fail these tests.
  for (final size in const [Size(320, 568), Size(1024, 1366)]) {
    testWidgets('sign in -> shift -> accept -> deliver -> earnings at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pumpApp(tester, MockClient((r) async => _fakeBackend(r)));
      await _signIn(tester);

      // Off shift: no orders yet.
      expect(find.text('Вы не на смене'), findsOneWidget);
      await tester.tap(find.text('Начать смену'));
      await tester.pumpAndSettle();

      // Orders joined with their customers, nearest first.
      expect(find.text('4 заказа'), findsOneWidget);
      final first = tester.widget<OrderCard>(find.byType(OrderCard).first).order;
      expect(first.customer.fullName, startsWith('Customer'));

      // The map view shows a pin with each fee.
      await tester.tap(find.byTooltip('Показать карту'));
      await tester.pumpAndSettle();
      expect(find.text('Склад'), findsOneWidget);
      await tester.tap(find.byTooltip('Показать список'));
      await tester.pumpAndSettle();

      // Open the nearest order and accept it.
      await tester.tap(find.byType(OrderCard).first);
      await tester.pumpAndSettle();
      expect(find.text('Заказ #${first.id}'), findsOneWidget);
      expect(find.text(DeliveryZone.pickupName), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Акция «Купи 5 — плати за 4»'),
        200,
        scrollable: find.descendant(
          of: find.byType(OrderDetailScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.tap(find.textContaining('Принять заказ'));
      await tester.pumpAndSettle();

      // Delivery screen: go through the steps.
      expect(find.text('Заберите заказ на складе'), findsOneWidget);
      await tester.tap(find.text('Заказ забран'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Я на месте'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Фото вручения'),
        200,
        scrollable: find.descendant(
          of: find.byType(DeliveryScreen),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('Фото вручения'), findsOneWidget);

      // No photo -> the app warns; complete anyway.
      await tester.tap(find.text('Завершить доставку'));
      await tester.pumpAndSettle();
      expect(find.text('Фото ещё нет'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Завершить'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Доставлен'), findsWidgets);
      await _dismissSnackBars(tester);

      // Back on the list the order is gone; Earnings shows it.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('3 заказа'), findsOneWidget);
      await tester.tap(find.text('Заработок'));
      await tester.pumpAndSettle();
      expect(find.textContaining('#${first.id} · ${first.customer.firstName}'),
          findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('deliveries'), contains('"status":"delivered"'));
    });
  }

  testWidgets('active tab advances steps; badge shows active count',
      (tester) async {
    await _pumpApp(tester, MockClient((r) async => _fakeBackend(r)));
    await _signIn(tester);
    await tester.tap(find.text('Начать смену'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(OrderCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Принять заказ'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _dismissSnackBars(tester);

    await tester.tap(find.text('В работе'));
    await tester.pumpAndSettle();
    expect(find.text('В работе (1/3)'), findsOneWidget);
    expect(find.text('Принят'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Заказ забран'));
    await tester.pumpAndSettle();
    expect(find.text('В пути'), findsOneWidget);
  });

  testWidgets('error state shows Retry and recovers', (tester) async {
    var fail = true;
    await _pumpApp(
      tester,
      MockClient((r) async => fail && r.url.path.endsWith('/carts')
          ? http.Response('oops', 500)
          : _fakeBackend(r)),
    );
    await _signIn(tester);
    await tester.tap(find.text('Начать смену'));
    await tester.pumpAndSettle();

    expect(find.text('Повторить'), findsOneWidget);
    expect(find.text('Ошибка сервера (500).'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderCard), findsWidgets);
  });

  testWidgets('log out returns to the sign-in screen', (tester) async {
    await _pumpApp(tester, MockClient((r) async => _fakeBackend(r)));
    await _signIn(tester);
    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();
    expect(find.text('Доставка заказов Clothing Store'), findsOneWidget);
  });

  testWidgets('on shift a new order arrives with a notification; tap opens it',
      (tester) async {
    _cartCount = 14; // 12 visible at start, 2 more "arrive" later
    const every = Duration(seconds: 40);
    final notifications = _FakeNotifications();
    await _pumpApp(
      tester,
      MockClient((r) async => _fakeBackend(r)),
      notifications: notifications,
      newOrderEvery: every,
    );
    await _signIn(tester);

    // Off shift: nothing arrives.
    await tester.pump(every);
    expect(notifications.shown, isEmpty);

    await tester.tap(find.text('Начать смену'));
    await tester.pumpAndSettle();
    expect(find.text('12 заказов'), findsOneWidget);
    expect(notifications.permissionAsked, 1);

    await tester.pump(every);
    await tester.pumpAndSettle();
    expect(notifications.shown, hasLength(1));
    final arrived = notifications.shown.single;
    expect(arrived.id, 13);
    expect(find.text('13 заказов'), findsOneWidget);

    // Tapping the notification opens the order; it is no longer "New".
    notifications.taps.add(arrived.id);
    await tester.pumpAndSettle();
    expect(find.text('Заказ #13'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Alerts off in Profile: orders still arrive, silently.
    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Уведомления о заказах'));
    await tester.pumpAndSettle();
    await tester.pump(every);
    await tester.pumpAndSettle();
    expect(notifications.shown, hasLength(1));

    // Unmount so the feed timer is cancelled.
    await tester.pumpWidget(const SizedBox());
  });
}
