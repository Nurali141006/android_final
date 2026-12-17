import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/delivery_order.dart';
import '../providers/deliveries_provider.dart';
import '../providers/location_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/shift_provider.dart';
import '../services/location_service.dart';
import '../utils/format.dart';
import '../widgets/delivery_map.dart';
import '../widgets/order_card.dart';
import '../widgets/state_views.dart';

/// Tab 1: orders waiting for a courier, as a list or on a map.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  bool _showMap = false;

  @override
  void initState() {
    super.initState();
    // Ask for GPS once the courier reaches the main screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final location = context.read<LocationProvider>();
      if (location.status == LocationStatus.unknown) location.refresh();
    });
  }

  Future<void> _refresh() => Future.wait([
        context.read<OrdersProvider>().load(),
        context.read<LocationProvider>().refresh(),
      ]);

  void _open(DeliveryOrder order) => context.push('/order/${order.id}', extra: order);

  @override
  Widget build(BuildContext context) {
    final onShift = context.watch<ShiftProvider>().onShift;
    final ordersProvider = context.watch<OrdersProvider>();
    final deliveries = context.watch<DeliveriesProvider>();
    final available = ordersProvider.orders
        .where((o) => !deliveries.isTaken(o.id))
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Новые заказы'),
        actions: [
          if (onShift) ...[
            IconButton(
              tooltip: _showMap ? 'Показать список' : 'Показать карту',
              onPressed: () => setState(() => _showMap = !_showMap),
              icon: Icon(_showMap ? Icons.view_list_outlined : Icons.map_outlined),
            ),
            PopupMenuButton<OrderSort>(
              tooltip: 'Сортировка',
              icon: const Icon(Icons.sort),
              initialValue: ordersProvider.sort,
              onSelected: ordersProvider.setSort,
              itemBuilder: (_) => [
                for (final s in OrderSort.values)
                  PopupMenuItem(value: s, child: Text(s.label)),
              ],
            ),
          ],
        ],
      ),
      body: !onShift
          ? EmptyView(
              icon: Icons.bedtime_outlined,
              title: 'Вы не на смене',
              subtitle: 'Начните смену, чтобы видеть и принимать заказы',
              action: FilledButton.icon(
                onPressed: () => context.read<ShiftProvider>().toggle(),
                icon: const Icon(Icons.play_arrow),
                label: const Text('Начать смену'),
              ),
            )
          : switch (ordersProvider.status) {
              LoadStatus.loading => const LoadingView(message: 'Загружаем заказы…'),
              LoadStatus.error => ErrorView(
                  message: ordersProvider.error ?? 'Неизвестная ошибка',
                  onRetry: ordersProvider.load,
                ),
              LoadStatus.success when _showMap => _OrdersMap(
                  orders: available,
                  onOpen: _open,
                ),
              LoadStatus.success => RefreshIndicator(
                  onRefresh: _refresh,
                  child: available.isEmpty
                      ? const EmptyView(
                          icon: Icons.inbox_outlined,
                          title: 'Сейчас заказов нет',
                          subtitle: 'Потяните вниз, чтобы обновить',
                        )
                      : _OrdersList(
                          orders: available,
                          activeCount: deliveries.activeCount,
                          onOpen: _open,
                        ),
                ),
            },
    );
  }
}

class _OrdersList extends StatelessWidget {
  const _OrdersList({
    required this.orders,
    required this.activeCount,
    required this.onOpen,
  });

  final List<DeliveryOrder> orders;
  final int activeCount;
  final ValueChanged<DeliveryOrder> onOpen;

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      itemCount: orders.length + 1,
      itemBuilder: (context, i) {
        final Widget child;
        if (i == 0) {
          child = Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                InfoLabel(Icons.inbox_outlined, ordersCount(orders.length)),
                InfoLabel(
                  Icons.delivery_dining_outlined,
                  '$activeCount/${DeliveriesProvider.maxActive} в работе',
                ),
                InfoLabel(Icons.my_location, location.description),
              ],
            ),
          );
        } else {
          final order = orders[i - 1];
          child = OrderCard(
            order: order,
            isNew: context.watch<OrdersProvider>().isNew(order.id),
            onTap: () => onOpen(order),
          );
        }
        // Readable line length on tablets.
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: child,
          ),
        );
      },
    );
  }
}

class _OrdersMap extends StatelessWidget {
  const _OrdersMap({required this.orders, required this.onOpen});

  final List<DeliveryOrder> orders;
  final ValueChanged<DeliveryOrder> onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final location = context.watch<LocationProvider>();
    return DeliveryMap(
      pins: [
        DeliveryMap.pickupPin(context),
        if (location.inCity) DeliveryMap.courierPin(location.position!),
        for (final o in orders)
          MapPin(
            point: o.location,
            icon: Icons.location_on,
            color: scheme.tertiary,
            label: money(o.fee),
            onTap: () => onOpen(o),
          ),
      ],
    );
  }
}
