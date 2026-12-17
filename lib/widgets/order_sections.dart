import 'package:flutter/material.dart';

import '../models/delivery_order.dart';
import '../services/launcher.dart';
import '../utils/delivery_zone.dart';
import '../utils/format.dart';
import 'customer_avatar.dart';
import 'network_image_box.dart';

/// Scrollable column of cards, centered and width-limited on tablets.
class CenteredList extends StatelessWidget {
  const CenteredList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final c in children)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: c,
            ),
          ),
      ],
    );
  }
}

/// Big main button pinned to the bottom of a screen.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Label / value" in a row of stats.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: highlight ? theme.colorScheme.primary : null,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Where to pick the order up.
class PickupCard extends StatelessWidget {
  const PickupCard({super.key, this.showRoute = false});

  final bool showRoute;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.store_outlined),
        title: const Text(DeliveryZone.pickupName),
        subtitle: const Text('Точка выдачи заказов'),
        trailing: showRoute
            ? IconButton(
                tooltip: 'Маршрут до склада',
                icon: const Icon(Icons.directions),
                onPressed: () async {
                  if (!await Launcher.route(DeliveryZone.pickup) && context.mounted) {
                    _snack(context, 'Не удалось открыть карты');
                  }
                },
              )
            : null,
      ),
    );
  }
}

/// Customer name, phone (tap to call) and address (tap for a route).
class CustomerCard extends StatelessWidget {
  const CustomerCard({super.key, required this.order});

  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final customer = order.customer;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: CustomerAvatar(customer: customer),
            title: Text(customer.fullName),
            subtitle: Text(customer.phone.isEmpty ? 'Телефон не указан' : customer.phone),
            trailing: IconButton.filledTonal(
              tooltip: 'Позвонить клиенту',
              icon: const Icon(Icons.call),
              onPressed: customer.phone.isEmpty
                  ? null
                  : () async {
                      if (!await Launcher.call(customer.phone) && context.mounted) {
                        _snack(context, 'Не удалось открыть звонилку');
                      }
                    },
            ),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(order.address),
            subtitle: const Text('Адрес доставки'),
            trailing: IconButton.filledTonal(
              tooltip: 'Маршрут до клиента',
              icon: const Icon(Icons.directions),
              onPressed: () async {
                if (!await Launcher.route(order.location) && context.mounted) {
                  _snack(context, 'Не удалось открыть карты');
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// What is inside the bag, with the store's prices and promotion.
/// Tapping a product opens it in the shop app.
class ItemsCard extends StatelessWidget {
  const ItemsCard({super.key, required this.order, this.initiallyExpanded = true});

  final DeliveryOrder order;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        leading: const Icon(Icons.inventory_2_outlined),
        title: Text(itemsCount(order.itemCount)),
        subtitle: Text('Сумма заказа ${money(order.total)}'),
        children: [
          for (final item in order.items)
            ListTile(
              leading: SizedBox.square(
                dimension: 44,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: NetworkImageBox(item.thumbnail, fit: BoxFit.cover),
                ),
              ),
              title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text([
                if (item.category.isNotEmpty) categoryLabel(item.category),
                '${item.quantity} × ${money(item.price)}',
                if (item.freeUnits > 0) 'в подарок: ${item.freeUnits}',
              ].join(' · ')),
              trailing: Text(money(item.total), style: theme.textTheme.bodyMedium),
              onTap: () async {
                if (!await Launcher.storeProduct(item.id) && context.mounted) {
                  _snack(context, 'Приложение Clothing Store не установлено');
                }
              },
            ),
          if (order.discount > 0)
            ListTile(
              leading: Icon(
                Icons.card_giftcard,
                color: theme.colorScheme.primary,
              ),
              title: const Text('Акция «Купи 5 — плати за 4»'),
              trailing: Text(
                '−${money(order.discount)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
