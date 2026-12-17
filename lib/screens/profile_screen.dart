import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/alerts_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/deliveries_provider.dart';
import '../providers/location_provider.dart';
import '../providers/shift_provider.dart';
import '../providers/theme_provider.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../utils/format.dart';
import '../widgets/order_sections.dart';

/// Tab 4: courier account, shift, location and settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final onShift = context.watch<ShiftProvider>().onShift;
    final isDark = context.watch<ThemeProvider>().isDark;
    final location = context.watch<LocationProvider>();
    final deliveries = context.watch<DeliveriesProvider>();
    final alerts = context.watch<AlertsProvider>().enabled;

    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: CenteredList(
        children: [
          const _CourierCard(),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    onShift ? Icons.play_circle : Icons.pause_circle_outline,
                    color: onShift ? Theme.of(context).colorScheme.primary : null,
                  ),
                  title: const Text('На смене'),
                  subtitle: Text(onShift ? 'Принимаете новые заказы' : 'Заказы не приходят'),
                  value: onShift,
                  onChanged: (_) => context.read<ShiftProvider>().toggle(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(alerts
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined),
                  title: const Text('Уведомления о заказах'),
                  subtitle: const Text('Сообщать о каждом новом заказе'),
                  value: alerts,
                  onChanged: (_) {
                    final provider = context.read<AlertsProvider>();
                    if (!provider.enabled) {
                      context.read<NotificationService>().requestPermission();
                    }
                    provider.toggle();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.my_location),
                  title: const Text('Геолокация'),
                  subtitle: Text(location.description),
                  trailing: location.status == LocationStatus.loading
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton(
                          tooltip: 'Обновить геолокацию',
                          icon: const Icon(Icons.refresh),
                          onPressed: location.refresh,
                        ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Тёмная тема'),
                  subtitle: const Text('Сохраняется на устройстве'),
                  value: isDark,
                  onChanged: (_) => context.read<ThemeProvider>().toggle(),
                ),
              ],
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.delivery_dining_outlined),
                  title: const Text('Активные доставки'),
                  trailing: Text('${deliveries.activeCount}'),
                ),
                ListTile(
                  leading: const Icon(Icons.task_alt),
                  title: const Text('Доставлено'),
                  trailing: Text('${deliveries.history.length}'),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Всего заработано'),
                  trailing: Text(money(deliveries.earnedTotal)),
                ),
              ],
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.link),
              title: Text('Ссылка на заказ'),
              subtitle: Text('narxoz://courier/order/1'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourierCard extends StatelessWidget {
  const _CourierCard();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final name = auth.username ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CircleAvatar(
              radius: 36,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: theme.textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 12),
            Text(name, style: theme.textTheme.titleLarge),
            Text('Курьер Clothing Store', style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, size: 16),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Токен в защищённом хранилище: ${auth.maskedToken}',
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.read<AuthProvider>().logout(),
              icon: const Icon(Icons.logout),
              label: const Text('Выйти'),
            ),
          ],
        ),
      ),
    );
  }
}
