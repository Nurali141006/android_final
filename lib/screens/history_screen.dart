import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/delivery.dart';
import '../providers/deliveries_provider.dart';
import '../utils/format.dart';
import '../widgets/order_sections.dart';
import '../widgets/state_views.dart';

/// Tab 3: earnings and finished deliveries.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deliveries = context.watch<DeliveriesProvider>();
    final history = deliveries.history;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Заработок')),
      body: CenteredList(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      StatTile(
                        label: 'Сегодня',
                        value: money(deliveries.earnedToday()),
                        highlight: true,
                      ),
                      StatTile(
                        label: 'За неделю',
                        value: money(deliveries.earnedThisWeek()),
                      ),
                      StatTile(label: 'За всё время', value: money(deliveries.earnedTotal)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      StatTile(label: 'Доставок', value: '${history.length}'),
                      StatTile(label: 'Путь', value: km(deliveries.distanceTotal)),
                      StatTile(
                        label: 'В среднем',
                        value: money(history.isEmpty
                            ? 0
                            : deliveries.earnedTotal / history.length),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
            child: Text('Доставленные заказы', style: theme.textTheme.titleMedium),
          ),
          if (history.isEmpty)
            const SizedBox(
              height: 280,
              child: EmptyView(
                icon: Icons.receipt_long_outlined,
                title: 'Доставок пока нет',
                subtitle: 'Здесь появятся выполненные заказы и оплата',
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final d in history) _HistoryTile(delivery: d),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.delivery});

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = delivery.photoPath;
    return ListTile(
      onTap: () => context.push('/delivery/${delivery.id}'),
      leading: CircleAvatar(
        foregroundImage: photo != null ? FileImage(File(photo)) : null,
        onForegroundImageError: photo != null ? (_, _) {} : null,
        child: const Icon(Icons.check),
      ),
      title: Text(
        '#${delivery.id} · ${delivery.order.customer.fullName}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${dateTimeOf(delivery.deliveredAt!)} · ${km(delivery.order.distanceKm)}',
      ),
      trailing: Text(
        '+${money(delivery.fee)}',
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
