import 'package:flutter/foundation.dart';

import '../models/delivery.dart';
import '../models/delivery_order.dart';
import '../services/storage_service.dart';

/// Why an order could not be accepted.
enum AcceptError {
  offShift('Начните смену, чтобы принимать заказы'),
  tooMany('Можно вести не больше ${DeliveriesProvider.maxActive} доставок сразу'),
  taken('Этот заказ уже забрали');

  const AcceptError(this.message);
  final String message;
}

/// Orders taken by the signed-in courier: active ones and history.
/// Everything is saved on the device.
class DeliveriesProvider extends ChangeNotifier {
  DeliveriesProvider(this._storage) : _all = _storage.readDeliveries();

  static const int maxActive = 3;

  final StorageService _storage;
  final List<Delivery> _all;

  /// Signed-in courier; set from AuthProvider by a ProxyProvider.
  String? courier;

  Iterable<Delivery> get _mine => _all.where((d) => d.courier == courier);

  /// Active deliveries, oldest first (deliver in the order accepted).
  List<Delivery> get active => _mine.where((d) => !d.status.isDone).toList()
    ..sort((a, b) => a.acceptedAt.compareTo(b.acceptedAt));

  /// Finished deliveries, newest first.
  List<Delivery> get history => _mine.where((d) => d.status.isDone).toList()
    ..sort((a, b) => b.deliveredAt!.compareTo(a.deliveredAt!));

  int get activeCount => _mine.where((d) => !d.status.isDone).length;

  /// Taken by anyone on this device (another courier account included).
  bool isTaken(int orderId) => _all.any((d) => d.id == orderId);

  /// The current courier's delivery of [orderId], if any.
  Delivery? byId(int orderId) {
    for (final d in _mine) {
      if (d.id == orderId) return d;
    }
    return null;
  }

  // ---------- Earnings ----------
  double earnedSince(DateTime from) => history
      .where((d) => !d.deliveredAt!.isBefore(from))
      .fold(0, (sum, d) => sum + d.fee);

  double earnedToday([DateTime? now]) {
    final n = now ?? DateTime.now();
    return earnedSince(DateTime(n.year, n.month, n.day));
  }

  double earnedThisWeek([DateTime? now]) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    return earnedSince(today.subtract(Duration(days: n.weekday - 1)));
  }

  double get earnedTotal => history.fold(0, (sum, d) => sum + d.fee);

  double get distanceTotal =>
      history.fold(0, (sum, d) => sum + d.order.distanceKm);

  // ---------- Actions ----------

  /// Takes [order]. Returns null on success, otherwise the reason.
  AcceptError? accept(DeliveryOrder order, {required bool onShift}) {
    final who = courier;
    if (!onShift || who == null) return AcceptError.offShift;
    if (isTaken(order.id)) return AcceptError.taken;
    if (activeCount >= maxActive) return AcceptError.tooMany;
    _all.add(Delivery(
      order: order,
      courier: who,
      status: DeliveryStatus.accepted,
      times: {DeliveryStatus.accepted: DateTime.now()},
    ));
    _save();
    return null;
  }

  /// Moves the delivery to its next step.
  void advance(int orderId) {
    final d = byId(orderId);
    final next = d?.status.next;
    if (d == null || next == null) return;
    _replace(d.copyWith(
      status: next,
      times: {...d.times, next: DateTime.now()},
    ));
  }

  void setPhoto(int orderId, String path) {
    final d = byId(orderId);
    if (d == null) return;
    _replace(d.copyWith(photoPath: path));
  }

  /// Gives an order back before it was picked up.
  bool release(int orderId) {
    final d = byId(orderId);
    if (d == null || d.status != DeliveryStatus.accepted) return false;
    _all.remove(d);
    _save();
    return true;
  }

  void _replace(Delivery updated) {
    final i = _all.indexWhere(
      (d) => d.id == updated.id && d.courier == updated.courier,
    );
    if (i < 0) return;
    _all[i] = updated;
    _save();
  }

  void _save() {
    notifyListeners();
    _storage.saveDeliveries(_all);
  }
}
