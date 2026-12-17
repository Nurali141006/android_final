import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../services/location_service.dart';
import '../utils/delivery_zone.dart';

/// Courier position on the map.
class LocationProvider extends ChangeNotifier {
  LocationProvider(this._service);

  final LocationService _service;

  LocationStatus _status = LocationStatus.unknown;
  LatLng? _position;

  LocationStatus get status => _status;
  LatLng? get position => _position;

  /// The courier is inside the delivery city (GPS can be anywhere,
  /// e.g. an emulator defaults to California).
  bool get inCity => _position != null && DeliveryZone.isInCity(_position!);

  /// Distance to the pickup point, only when inside the city.
  double? get distanceToPickupKm =>
      inCity ? DeliveryZone.distanceKm(_position!, DeliveryZone.pickup) : null;

  Future<void> refresh() async {
    if (_status == LocationStatus.loading) return;
    _status = LocationStatus.loading;
    notifyListeners();
    final result = await _service.current();
    _status = result.status;
    _position = result.position ?? _position;
    notifyListeners();
  }

  String get description => switch (_status) {
        LocationStatus.unknown || LocationStatus.loading => 'Определяем место…',
        LocationStatus.denied => 'Нет доступа к геолокации',
        LocationStatus.disabled => 'Геолокация выключена',
        LocationStatus.error => 'Не удалось определить место',
        LocationStatus.ready => inCity
            ? '${distanceToPickupKm!.toStringAsFixed(1)} км до склада'
            : 'Вне зоны доставки',
      };
}
