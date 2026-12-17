import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/delivery_order.dart';
import '../utils/format.dart';

/// "New order" notifications. An interface so tests can use a fake.
abstract class NotificationService {
  /// Asks the user to allow notifications (Android 13+, iOS).
  Future<bool> requestPermission();

  Future<void> showNewOrder(DeliveryOrder order);

  /// Order ids of notifications the courier tapped while the app was running.
  Stream<int> get openedOrders;

  /// Order id of the notification that launched the app, once.
  int? takeLaunchOrderId();
}

/// Local notifications shown by the device itself.
///
/// A real server push needs Firebase Cloud Messaging and a backend.
/// Here the app gets new orders by itself (see NewOrderFeed) and shows
/// the same kind of system notification.
class LocalNotificationService implements NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _opened = StreamController<int>.broadcast();
  int? _launchOrderId;

  static const _channel = AndroidNotificationDetails(
    'new_orders',
    'Новые заказы',
    channelDescription: 'Новый заказ ждёт курьера',
    importance: Importance.high,
    priority: Priority.high,
    icon: 'ic_stat_order',
    category: AndroidNotificationCategory.message,
  );

  /// Must be called before runApp().
  Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_order'),
          // Permission is asked when the shift starts, not at launch.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final id = int.tryParse(response.payload ?? '');
          if (id != null) _opened.add(id);
        },
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _launchOrderId = int.tryParse(launch?.notificationResponse?.payload ?? '');
      }
    } catch (e) {
      // Notifications are a bonus: the app must work without them.
      debugPrint('Notifications unavailable: $e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
    } catch (_) {}
    return false;
  }

  @override
  Future<void> showNewOrder(DeliveryOrder order) async {
    try {
      await _plugin.show(
        id: order.id,
        title: 'Новый заказ #${order.id} · ${money(order.fee)}',
        body: '${km(order.distanceKm)} · ${itemsCount(order.itemCount)} · ${order.address}',
        notificationDetails: const NotificationDetails(
          android: _channel,
          iOS: DarwinNotificationDetails(),
        ),
        payload: '${order.id}',
      );
    } catch (e) {
      debugPrint('Could not show notification: $e');
    }
  }

  @override
  Stream<int> get openedOrders => _opened.stream;

  @override
  int? takeLaunchOrderId() {
    final id = _launchOrderId;
    _launchOrderId = null;
    return id;
  }
}
