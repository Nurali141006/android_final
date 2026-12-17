import 'package:flutter/foundation.dart';

import '../models/delivery_order.dart';
import '../services/api_service.dart';

enum LoadStatus { loading, success, error }

enum OrderSort {
  nearest('Сначала ближние'),
  bestFee('Сначала дорогие'),
  fewestItems('Меньше товаров');

  const OrderSort(this.label);
  final String label;
}

/// Orders waiting for a courier, loaded from the API.
///
/// Only the first [initialVisible] orders are shown at start; NewOrderFeed
/// "receives" the rest one by one with [releaseNext].
class OrdersProvider extends ChangeNotifier {
  OrdersProvider(this._api);

  static const int initialVisible = 12;
  static const int poolSize = 50;

  final ApiService _api;

  LoadStatus _status = LoadStatus.loading;
  String? _error;
  List<DeliveryOrder> _pool = const [];
  int _visible = 0;
  final Set<int> _newIds = {};
  OrderSort _sort = OrderSort.nearest;
  int _request = 0;

  LoadStatus get status => _status;
  String? get error => _error;
  OrderSort get sort => _sort;

  /// All loaded orders in the chosen sort order.
  List<DeliveryOrder> get orders {
    final list = _pool.take(_visible).toList();
    switch (_sort) {
      case OrderSort.nearest:
        list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      case OrderSort.bestFee:
        list.sort((a, b) => b.fee.compareTo(a.fee));
      case OrderSort.fewestItems:
        list.sort((a, b) => a.itemCount.compareTo(b.itemCount));
    }
    return list;
  }

  DeliveryOrder? byId(int id) {
    for (final o in _pool) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Arrived after the start and not opened yet.
  bool isNew(int id) => _newIds.contains(id);

  void markSeen(int id) {
    if (_newIds.remove(id)) notifyListeners();
  }

  /// Makes the next order of the pool visible. Null when none are left.
  DeliveryOrder? releaseNext() {
    if (_status != LoadStatus.success || _visible >= _pool.length) return null;
    final order = _pool[_visible++];
    _newIds.add(order.id);
    notifyListeners();
    return order;
  }

  void setSort(OrderSort sort) {
    if (sort == _sort) return;
    _sort = sort;
    notifyListeners();
  }

  /// Loads orders. On pull-to-refresh the old list stays visible
  /// until the new one arrives; a failed refresh keeps it too.
  Future<void> load() async {
    final request = ++_request;
    if (_pool.isEmpty) {
      _status = LoadStatus.loading;
      _error = null;
      notifyListeners();
    }
    try {
      final orders = await _api.fetchOrders(limit: poolSize);
      if (request != _request) return; // a newer load already started
      _pool = orders;
      // Keep orders that already "arrived" visible after a refresh.
      _visible = (_visible == 0 ? initialVisible : _visible).clamp(0, orders.length);
      _status = LoadStatus.success;
      _error = null;
    } catch (e) {
      if (request != _request) return;
      _error = e.toString();
      if (_pool.isEmpty) _status = LoadStatus.error;
    }
    notifyListeners();
  }
}
