import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/delivery_order.dart';
import '../providers/deliveries_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/shift_provider.dart';
import '../services/api_service.dart';
import '../utils/delivery_zone.dart';
import '../utils/format.dart';
import '../widgets/delivery_map.dart';
import '../widgets/order_sections.dart';
import '../widgets/state_views.dart';

/// Order before it is taken: route, customer, items and "Accept order".
/// Also opened by the deep link narxoz://courier/order/{id}.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId, this.initial});

  final int orderId;
  final DeliveryOrder? initial;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  DeliveryOrder? _order;
  String? _error;

  @override
  void initState() {
    super.initState();
    _order = widget.initial ??
        context.read<OrdersProvider>().byId(widget.orderId);
    if (_order == null) _load();
    // Opened -> no longer "New" (after the frame: not during build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrdersProvider>().markSeen(widget.orderId);
    });
  }

  /// Deep link: the order is not in the list yet, load it by id.
  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final order = await context.read<ApiService>().fetchOrder(widget.orderId);
      if (mounted) setState(() => _order = order);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  void _accept(DeliveryOrder order) {
    final error = context.read<DeliveriesProvider>().accept(
          order,
          onShift: context.read<ShiftProvider>().onShift,
        );
    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text('Заказ #${order.id} принят. Заберите его на складе')),
    );
    context.pushReplacement('/delivery/${order.id}');
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return Scaffold(
      appBar: AppBar(title: Text('Заказ #${widget.orderId}')),
      body: order != null
          ? _Body(order: order)
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : const LoadingView(message: 'Загружаем заказ…'),
      bottomNavigationBar: order == null ? null : _AcceptBar(order: order, onAccept: _accept),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.order});

  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CenteredList(
      children: [
        SizedBox(
          height: 220,
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: DeliveryMap(
              interactive: false,
              route: [DeliveryZone.pickup, order.location],
              pins: [
                DeliveryMap.pickupPin(context),
                MapPin(
                  point: order.location,
                  icon: Icons.location_on,
                  color: scheme.tertiary,
                  label: 'Клиент',
                ),
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              children: [
                StatTile(label: 'Ваша оплата', value: money(order.fee), highlight: true),
                StatTile(label: 'Путь', value: km(order.distanceKm)),
                StatTile(label: 'Время', value: '~${order.etaMinutes} мин'),
              ],
            ),
          ),
        ),
        const PickupCard(),
        CustomerCard(order: order),
        ItemsCard(order: order),
      ],
    );
  }
}

class _AcceptBar extends StatelessWidget {
  const _AcceptBar({required this.order, required this.onAccept});

  final DeliveryOrder order;
  final ValueChanged<DeliveryOrder> onAccept;

  @override
  Widget build(BuildContext context) {
    final deliveries = context.watch<DeliveriesProvider>();
    final onShift = context.watch<ShiftProvider>().onShift;
    final mine = deliveries.byId(order.id);

    final Widget button;
    if (mine != null) {
      button = FilledButton.icon(
        onPressed: () => context.pushReplacement('/delivery/${order.id}'),
        icon: const Icon(Icons.delivery_dining),
        label: const Text('Открыть доставку'),
      );
    } else if (deliveries.isTaken(order.id)) {
      button = const FilledButton(
        onPressed: null,
        child: Text('Заказ у другого курьера'),
      );
    } else if (!onShift) {
      button = FilledButton.tonalIcon(
        onPressed: () => context.read<ShiftProvider>().toggle(),
        icon: const Icon(Icons.play_arrow),
        label: const Text('Начать смену'),
      );
    } else {
      button = FilledButton.icon(
        onPressed: () => onAccept(order),
        icon: const Icon(Icons.check),
        label: Text('Принять заказ · ${money(order.fee)}'),
      );
    }
    return BottomActionBar(child: button);
  }
}
