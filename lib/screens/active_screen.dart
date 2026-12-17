import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/delivery.dart';
import '../providers/deliveries_provider.dart';
import '../utils/format.dart';
import '../widgets/customer_avatar.dart';
import '../widgets/delivery_timeline.dart';
import '../widgets/order_card.dart';
import '../widgets/state_views.dart';

/// Tab 2: orders the courier is delivering right now.
class ActiveScreen extends StatelessWidget {
  const ActiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final active = context.watch<DeliveriesProvider>().active;
    return Scaffold(
      appBar: AppBar(
        title: Text('В работе (${active.length}/${DeliveriesProvider.maxActive})'),
      ),
      body: active.isEmpty
          ? EmptyView(
              icon: Icons.delivery_dining_outlined,
              title: 'Нет активных доставок',
              subtitle: 'Примите заказ, чтобы начать доставку',
              action: FilledButton(
                onPressed: () => context.go('/orders'),
                child: const Text('Найти заказы'),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: active.length,
              itemBuilder: (context, i) => Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: _ActiveCard(delivery: active[i]),
                ),
              ),
            ),
    );
  }
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({required this.delivery});

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final order = delivery.order;
    final status = delivery.status;
    void open() => context.push('/delivery/${delivery.id}');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CustomerAvatar(customer: order.customer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '#${order.id} · ${order.customer.fullName}',
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          order.address,
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(status: status),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: status.progress,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        InfoLabel(Icons.payments_outlined, money(delivery.fee)),
                        InfoLabel(Icons.schedule, 'с ${timeOf(delivery.acceptedAt)}'),
                      ],
                    ),
                  ),
                  // The last step needs the photo screen, the others are one tap.
                  status == DeliveryStatus.arrived
                      ? FilledButton.tonal(onPressed: open, child: const Text('Завершить'))
                      : FilledButton.tonal(
                          onPressed: () => context
                              .read<DeliveriesProvider>()
                              .advance(delivery.id),
                          child: Text(status.nextActionLabel!),
                        ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
