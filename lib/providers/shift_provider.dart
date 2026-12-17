import 'package:flutter/foundation.dart';

import '../services/storage_service.dart';

/// "On shift" switch: only a courier on shift sees and accepts orders.
class ShiftProvider extends ChangeNotifier {
  ShiftProvider(this._storage) : _onShift = _storage.readOnShift();

  final StorageService _storage;
  bool _onShift;

  bool get onShift => _onShift;

  Future<void> toggle() async {
    _onShift = !_onShift;
    notifyListeners();
    await _storage.saveOnShift(_onShift);
  }
}
