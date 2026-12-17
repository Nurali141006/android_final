import 'package:flutter/material.dart';

import '../services/storage_service.dart';

/// Holds the light/dark choice. The initial value is read synchronously
/// from SharedPreferences in main() *before* runApp(), so there is no
/// "white flash" on start.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._storage) : _isDark = _storage.readDarkMode() ?? false;

  final StorageService _storage;
  bool _isDark;

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  Future<void> toggle() async {
    _isDark = !_isDark;
    notifyListeners();
    await _storage.saveDarkMode(_isDark);
  }
}
