import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/alerts_provider.dart';
import '../providers/deliveries_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/shift_provider.dart';
import '../services/notification_service.dart';

/// How often a new order comes in; null turns the feed off (tests).
class OrderFeedConfig {
  const OrderFeedConfig(this.interval);
  final Duration? interval;
}

/// Simulates the store's incoming orders while the courier is on shift.
///
/// DummyJSON never gets new orders, so the app shows only part of them at
/// first and "receives" the next one every [OrderFeedConfig.interval],
/// with a notification. It lives in the main shell, so it runs only for a
/// signed-in courier, and also while the app is in the background.
class NewOrderFeed extends StatefulWidget {
  const NewOrderFeed({super.key, required this.child});

  final Widget child;

  @override
  State<NewOrderFeed> createState() => _NewOrderFeedState();
}

class _NewOrderFeedState extends State<NewOrderFeed> {
  late final ShiftProvider _shift;
  Timer? _timer;
  bool _askedPermission = false;

  @override
  void initState() {
    super.initState();
    _shift = context.read<ShiftProvider>()..addListener(_sync);
    _sync();
  }

  @override
  void dispose() {
    _shift.removeListener(_sync);
    _timer?.cancel();
    super.dispose();
  }

  void _sync() {
    final interval = context.read<OrderFeedConfig>().interval;
    final run = _shift.onShift && interval != null;
    if (run && _timer == null) {
      _timer = Timer.periodic(interval, (_) => _tick());
      _askPermissionOnce();
    } else if (!run) {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Asked when the first shift starts: the courier knows why.
  void _askPermissionOnce() {
    if (_askedPermission || !context.read<AlertsProvider>().enabled) return;
    _askedPermission = true;
    context.read<NotificationService>().requestPermission();
  }

  void _tick() {
    if (!mounted) return;
    final orders = context.read<OrdersProvider>();
    final deliveries = context.read<DeliveriesProvider>();
    var order = orders.releaseNext();
    while (order != null && deliveries.isTaken(order.id)) {
      order = orders.releaseNext();
    }
    if (order == null) return;
    if (context.read<AlertsProvider>().enabled) {
      context.read<NotificationService>().showNewOrder(order);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
