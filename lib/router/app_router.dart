import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/delivery_order.dart';
import '../providers/auth_provider.dart';
import '../screens/active_screen.dart';
import '../screens/delivery_screen.dart';
import '../screens/history_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/order_detail_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/profile_screen.dart';
import '../widgets/state_views.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// App routes.
///
/// * Every screen except /login needs a signed-in courier.
/// * Deep link `narxoz://courier/order/42` arrives with path `/order/42`
///   and opens [OrderDetailScreen]. A signed-out courier signs in first
///   and is then taken to the link (`/login?from=/order/42`).
GoRouter createRouter(AuthProvider auth) => GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/orders',
      refreshListenable: auth,
      redirect: (context, state) {
        final atLogin = state.matchedLocation == '/login';
        if (!auth.isLoggedIn) {
          if (atLogin) return null;
          final from = state.uri.toString();
          return from == '/orders' || from == '/'
              ? '/login'
              : Uri(path: '/login', queryParameters: {'from': from}).toString();
        }
        if (atLogin) {
          final from = state.uri.queryParameters['from'];
          return (from != null && from.startsWith('/')) ? from : '/orders';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', redirect: (_, _) => '/orders'),
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => MainShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/active', builder: (_, _) => const ActiveScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
            ]),
          ],
        ),
        GoRoute(
          path: '/order/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');
            if (id == null) return const _NotFoundScreen();
            final extra = state.extra;
            return OrderDetailScreen(
              orderId: id,
              initial: extra is DeliveryOrder ? extra : null,
            );
          },
        ),
        GoRoute(
          path: '/delivery/:id',
          parentNavigatorKey: _rootNavigatorKey,
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');
            if (id == null) return const _NotFoundScreen();
            return DeliveryScreen(orderId: id);
          },
        ),
      ],
      errorBuilder: (context, state) => const _NotFoundScreen(),
    );

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Не найдено')),
      body: EmptyView(
        icon: Icons.link_off,
        title: 'Страница не найдена',
        action: FilledButton(
          onPressed: () => context.go('/orders'),
          child: const Text('К заказам'),
        ),
      ),
    );
  }
}
