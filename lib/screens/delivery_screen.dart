import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/delivery.dart';
import '../providers/deliveries_provider.dart';
import '../providers/location_provider.dart';
import '../services/photo_service.dart';
import '../utils/delivery_zone.dart';
import '../utils/format.dart';
import '../widgets/delivery_map.dart';
import '../widgets/delivery_timeline.dart';
import '../widgets/order_sections.dart';
import '../widgets/state_views.dart';

/// A taken order: route, steps, proof-of-delivery photo.
class DeliveryScreen extends StatelessWidget {
  const DeliveryScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context) {
    final delivery = context.watch<DeliveriesProvider>().byId(orderId);
    if (delivery == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Заказ #$orderId')),
        body: EmptyView(
          icon: Icons.search_off,
          title: 'Доставка не найдена',
          action: FilledButton(
            onPressed: () => context.go('/orders'),
            child: const Text('К заказам'),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Заказ #$orderId'),
        actions: [
          if (delivery.status == DeliveryStatus.accepted)
            PopupMenuButton<String>(
              tooltip: 'Ещё',
              onSelected: (_) => _release(context, delivery),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'release', child: Text('Вернуть заказ')),
              ],
            ),
        ],
      ),
      body: _Body(delivery: delivery),
      bottomNavigationBar: delivery.status.isDone
          ? null
          : BottomActionBar(
              child: FilledButton.icon(
                onPressed: () => _next(context, delivery),
                icon: Icon(
                  delivery.status == DeliveryStatus.arrived
                      ? Icons.task_alt
                      : Icons.arrow_forward,
                ),
                label: Text(delivery.status.nextActionLabel!),
              ),
            ),
    );
  }

  Future<void> _next(BuildContext context, Delivery delivery) async {
    final deliveries = context.read<DeliveriesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (delivery.status == DeliveryStatus.arrived && delivery.photoPath == null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Фото ещё нет'),
          content: const Text(
            'Фото переданного заказа защитит вас, если клиент скажет, '
            'что ничего не получил. Завершить без фото?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Сделать фото'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Завершить'),
            ),
          ],
        ),
      );
      if (ok != true) {
        if (ok == false && context.mounted) await _takePhoto(context, delivery);
        return;
      }
    }
    deliveries.advance(delivery.id);
    if (delivery.status.next == DeliveryStatus.delivered) {
      messenger.showSnackBar(
        SnackBar(content: Text('Доставлено! Вы заработали ${money(delivery.fee)}')),
      );
    }
  }

  Future<void> _release(BuildContext context, Delivery delivery) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Вернуть заказ?'),
        content: const Text('Его сможет взять другой курьер.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Вернуть'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    if (context.read<DeliveriesProvider>().release(delivery.id)) {
      context.go('/orders');
    }
  }
}

Future<void> _takePhoto(BuildContext context, Delivery delivery) async {
  final deliveries = context.read<DeliveriesProvider>();
  final messenger = ScaffoldMessenger.of(context);
  try {
    final path = await context.read<PhotoService>().takePhoto(delivery.id);
    if (path != null) deliveries.setPhoto(delivery.id, path);
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('Камера недоступна')));
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.delivery});

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final order = delivery.order;
    final location = context.watch<LocationProvider>();
    final status = delivery.status;
    // Before pickup the courier heads to the store, then to the customer.
    final headingToStore = status == DeliveryStatus.accepted;

    return CenteredList(
      children: [
        if (!status.isDone)
          SizedBox(
            height: 220,
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: DeliveryMap(
                interactive: false,
                route: [
                  if (location.inCity) location.position!,
                  if (headingToStore || !location.inCity) DeliveryZone.pickup,
                  if (!headingToStore || !location.inCity) order.location,
                ],
                pins: [
                  DeliveryMap.pickupPin(context),
                  MapPin(
                    point: order.location,
                    icon: Icons.location_on,
                    color: scheme.tertiary,
                    label: 'Клиент',
                  ),
                  if (location.inCity) DeliveryMap.courierPin(location.position!),
                ],
              ),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        status.isDone
                            ? 'Доставлен: ${dateTimeOf(delivery.deliveredAt!)}'
                            : headingToStore
                                ? 'Заберите заказ на складе'
                                : status == DeliveryStatus.pickedUp
                                    ? 'Отвезите заказ клиенту'
                                    : 'Передайте заказ клиенту',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      money(delivery.fee),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: status.progress,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),
                DeliveryTimeline(delivery: delivery),
              ],
            ),
          ),
        ),
        if (status == DeliveryStatus.arrived || delivery.photoPath != null)
          _PhotoCard(delivery: delivery),
        if (headingToStore) const PickupCard(showRoute: true),
        CustomerCard(order: order),
        ItemsCard(order: order, initiallyExpanded: headingToStore),
      ],
    );
  }
}

/// Proof-of-delivery photo: take, retake, view.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.delivery});

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final path = delivery.photoPath;
    final canEdit = !delivery.status.isDone;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Фото вручения'),
            subtitle: Text(path == null ? 'Снимите переданный заказ' : 'Фото сохранено'),
            trailing: canEdit
                ? TextButton(
                    onPressed: () => _takePhoto(context, delivery),
                    child: Text(path == null ? 'Снять' : 'Переснять'),
                  )
                : null,
          ),
          if (path != null)
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(Icons.broken_image_outlined, size: 40),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
