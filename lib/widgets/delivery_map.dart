import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../utils/delivery_zone.dart';

/// A point on the map.
class MapPin {
  const MapPin({
    required this.point,
    required this.icon,
    required this.color,
    this.label,
    this.onTap,
  });

  final LatLng point;
  final IconData icon;
  final Color color;
  final String? label;
  final VoidCallback? onTap;
}

/// OpenStreetMap map (no API key needed) with pins and an optional route line.
class DeliveryMap extends StatelessWidget {
  const DeliveryMap({
    super.key,
    required this.pins,
    this.route,
    this.interactive = true,
  });

  /// Tests turn tiles off: there is no network in widget tests.
  static bool tilesEnabled = true;

  final List<MapPin> pins;
  final List<LatLng>? route;
  final bool interactive;

  /// The warehouse pin.
  static MapPin pickupPin(BuildContext context) => MapPin(
        point: DeliveryZone.pickup,
        icon: Icons.store,
        color: Theme.of(context).colorScheme.primary,
        label: 'Склад',
      );

  /// The courier's own position.
  static MapPin courierPin(LatLng point) => MapPin(
        point: point,
        icon: Icons.delivery_dining,
        color: Colors.blue,
        label: 'Вы',
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final points = pins.map((p) => p.point).toList();
    return FlutterMap(
      options: MapOptions(
        initialCenter: points.isEmpty ? DeliveryZone.pickup : points.first,
        initialZoom: 14,
        initialCameraFit: points.length > 1
            ? CameraFit.coordinates(
                coordinates: points,
                padding: const EdgeInsets.fromLTRB(40, 64, 40, 24),
                maxZoom: 16,
              )
            : null,
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        if (tilesEnabled)
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'kz.narxoz.courier',
          )
        else
          ColoredBox(color: scheme.surfaceContainerHighest),
        if (route != null && route!.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(
                points: route!,
                strokeWidth: 4,
                color: scheme.primary.withValues(alpha: 0.8),
                pattern: StrokePattern.dashed(segments: const [12, 8]),
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final pin in pins)
              Marker(
                point: pin.point,
                width: 96,
                height: 64,
                // The tip of the pin icon sits exactly on the point.
                alignment: Alignment.topCenter,
                child: _PinView(pin: pin),
              ),
          ],
        ),
        if (tilesEnabled)
          SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
      ],
    );
  }
}

class _PinView extends StatelessWidget {
  const _PinView({required this.pin});

  final MapPin pin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: pin.onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (pin.label != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: pin.color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                pin.label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(color: Colors.white),
              ),
            ),
          Icon(pin.icon, color: pin.color, size: 30),
        ],
      ),
    );
  }
}
