import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/alerts_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/deliveries_provider.dart';
import 'providers/location_provider.dart';
import 'providers/orders_provider.dart';
import 'providers/shift_provider.dart';
import 'providers/theme_provider.dart';
import 'router/app_router.dart';
import 'services/api_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/photo_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'widgets/new_order_feed.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Keep the native splash until local data is loaded.
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  // Load SharedPreferences BEFORE runApp(): theme, shift and deliveries are
  // available synchronously on the very first frame (no theme flicker).
  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);
  final api = ApiService();

  final auth = AuthProvider(api, storage);
  await auth.restore();

  final notifications = LocalNotificationService();
  await notifications.init();

  runApp(CourierApp(
    storage: storage,
    api: api,
    auth: auth,
    location: GeolocatorLocationService(),
    photos: CameraPhotoService(),
    notifications: notifications,
    newOrderEvery: const Duration(seconds: 40),
  ));
  FlutterNativeSplash.remove();
}

class CourierApp extends StatefulWidget {
  const CourierApp({
    super.key,
    required this.storage,
    required this.api,
    required this.auth,
    required this.location,
    required this.photos,
    required this.notifications,
    this.newOrderEvery,
  });

  final StorageService storage;
  final ApiService api;
  final AuthProvider auth;
  final LocationService location;
  final PhotoService photos;
  final NotificationService notifications;

  /// How often a simulated new order arrives; null turns it off.
  final Duration? newOrderEvery;

  @override
  State<CourierApp> createState() => _CourierAppState();
}

class _CourierAppState extends State<CourierApp> {
  // Created once, so hot reload / theme changes don't reset navigation.
  late final GoRouter _router = createRouter(widget.auth);
  StreamSubscription<int>? _openedSub;

  @override
  void initState() {
    super.initState();
    // Tapping a "new order" notification opens that order.
    _openedSub = widget.notifications.openedOrders.listen(_openOrder);
    final launchId = widget.notifications.takeLaunchOrderId();
    if (launchId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openOrder(launchId));
    }
  }

  void _openOrder(int id) => _router.push('/order/$id');

  @override
  void dispose() {
    _openedSub?.cancel();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiService>.value(value: widget.api),
        Provider<PhotoService>.value(value: widget.photos),
        Provider<NotificationService>.value(value: widget.notifications),
        Provider.value(value: OrderFeedConfig(widget.newOrderEvery)),
        ChangeNotifierProvider(create: (_) => AlertsProvider(widget.storage)),
        ChangeNotifierProvider.value(value: widget.auth),
        ChangeNotifierProvider(create: (_) => ThemeProvider(widget.storage)),
        ChangeNotifierProvider(create: (_) => ShiftProvider(widget.storage)),
        ChangeNotifierProvider(create: (_) => LocationProvider(widget.location)),
        // Lazy: orders load when the courier first opens the Orders tab.
        ChangeNotifierProvider(create: (_) => OrdersProvider(widget.api)..load()),
        // Deliveries belong to the signed-in courier.
        ChangeNotifierProxyProvider<AuthProvider, DeliveriesProvider>(
          create: (_) => DeliveriesProvider(widget.storage),
          update: (_, auth, deliveries) => deliveries!..courier = auth.username,
        ),
      ],
      child: Builder(
        builder: (context) => MaterialApp.router(
          title: 'Clothing Courier',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: context.watch<ThemeProvider>().themeMode,
          routerConfig: _router,
          // Cap huge system font sizes so layouts never overflow.
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: child!,
          ),
        ),
      ),
    );
  }
}
