import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Geography of the delivery zone: the pickup point, distances and fees.
///
/// DummyJSON gives every user random coordinates anywhere on Earth, which
/// would make distances meaningless. So each order is placed
/// *deterministically* (same order id -> same point every time) at 1–9 km
/// from the store's warehouse in Almaty.
abstract final class DeliveryZone {
  /// Where couriers pick orders up.
  static const LatLng pickup = LatLng(43.2380, 76.8829);
  static const String pickupName = 'Склад Clothing Store';

  /// GPS positions farther than this from [pickup] are treated as
  /// "outside the city" (e.g. an emulator located in California).
  static const double cityRadiusKm = 50;

  static const double baseFee = 2.5;
  static const double feePerKm = 0.6;

  /// Average courier speed in the city, used for the ETA.
  static const double speedKmh = 25;

  static const _streets = [
    'пр. Абая',
    'ул. Толе би',
    'ул. Сатпаева',
    'ул. Жандосова',
    'пр. Аль-Фараби',
    'пр. Достык',
    'пр. Райымбека',
    'ул. Розыбакиева',
    'ул. Тимирязева',
    'ул. Навои',
    'ул. Фурманова',
    'ул. Гоголя',
  ];

  /// Deterministic pseudo-random number in [0, 1) for a seed and a salt.
  static double _unit(int seed, int salt) {
    var x = (seed * 73856093) ^ (salt * 19349663);
    x = (x * 1103515245 + 12345) & 0x7fffffff;
    x = (x * 1103515245 + 12345) & 0x7fffffff;
    return x / 0x80000000;
  }

  /// Customer location for order [seed]: 1–9 km from [pickup].
  static LatLng placeCustomer(int seed) {
    final angle = _unit(seed, 1) * 2 * math.pi;
    final km = 1 + _unit(seed, 2) * 8;
    final lat = pickup.latitude + km / 111.32 * math.cos(angle);
    final lng = pickup.longitude +
        km / (111.32 * math.cos(pickup.latitude * math.pi / 180)) *
            math.sin(angle);
    return LatLng(_round6(lat), _round6(lng));
  }

  /// Street address for order [seed], e.g. "пр. Абая, 112, кв. 45, Алматы".
  static String addressFor(int seed) {
    final street = _streets[(_unit(seed, 3) * _streets.length).floor()];
    final house = 1 + (_unit(seed, 4) * 199).floor();
    final apt = 1 + (_unit(seed, 5) * 150).floor();
    return '$street, $house, кв. $apt, Алматы';
  }

  /// Straight-line distance in km (haversine).
  static double distanceKm(LatLng a, LatLng b) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLng = rad(b.longitude - a.longitude);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitude)) *
            math.cos(rad(b.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(h));
  }

  /// Courier fee: base + per km, rounded to 10 cents.
  static double feeFor(double km) => ((baseFee + feePerKm * km) * 10).round() / 10;

  /// Estimated minutes for [km] (plus 5 min for hand-over).
  static int etaMinutes(double km) => (km / speedKmh * 60).round() + 5;

  static bool isInCity(LatLng p) => distanceKm(p, pickup) <= cityRadiusKm;

  static double _round6(double v) => (v * 1e6).round() / 1e6;
}
