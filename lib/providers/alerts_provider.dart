import 'package:flutter/foundation.dart';

import '../services/storage_service.dart';

/// "New order alerts" switch in the profile.
class AlertsProvider extends ChangeNotifier {
  AlertsProvider(this._storage) : _enabled = _storage.readOrderAlerts();

  final StorageService _storage;
  bool _enabled;

  bool get enabled => _enabled;

  Future<void> toggle() async {
    _enabled = !_enabled;
    notifyListeners();
    await _storage.saveOrderAlerts(_enabled);
  }
}
