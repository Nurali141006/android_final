import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/delivery.dart';

/// Single place that knows how data is written to disk.
///
/// * Non-sensitive data (theme, shift, deliveries) -> SharedPreferences + jsonEncode
/// * Sensitive data (auth token) -> flutter_secure_storage
///   (Android Keystore / iOS Keychain)
class StorageService {
  StorageService(this._prefs, {FlutterSecureStorage? secureStorage})
      : _secure = secureStorage ?? const FlutterSecureStorage();

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  static const _kDarkMode = 'dark_mode';
  static const _kOnShift = 'on_shift';
  static const _kDeliveries = 'deliveries';
  static const _kOrderAlerts = 'order_alerts';
  static const _kToken = 'auth_token';
  static const _kUsername = 'auth_username';

  // ---------- Theme ----------
  bool? readDarkMode() => _prefs.getBool(_kDarkMode);

  Future<void> saveDarkMode(bool isDark) => _prefs.setBool(_kDarkMode, isDark);

  // ---------- Shift ----------
  bool readOnShift() => _prefs.getBool(_kOnShift) ?? false;

  Future<void> saveOnShift(bool value) => _prefs.setBool(_kOnShift, value);

  // ---------- New order alerts ----------
  bool readOrderAlerts() => _prefs.getBool(_kOrderAlerts) ?? true;

  Future<void> saveOrderAlerts(bool value) => _prefs.setBool(_kOrderAlerts, value);

  // ---------- Deliveries ----------
  List<Delivery> readDeliveries() {
    final raw = _prefs.getString(_kDeliveries);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Delivery.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return []; // corrupted cache must never crash the app
    }
  }

  Future<void> saveDeliveries(List<Delivery> deliveries) => _prefs.setString(
        _kDeliveries,
        jsonEncode(deliveries.map((e) => e.toJson()).toList()),
      );

  // ---------- Secure auth ----------
  Future<String?> readToken() => _secure.read(key: _kToken);

  Future<String?> readUsername() => _secure.read(key: _kUsername);

  Future<void> saveSession({
    required String username,
    required String token,
  }) async {
    await _secure.write(key: _kUsername, value: username);
    await _secure.write(key: _kToken, value: token);
  }

  Future<void> clearSession() async {
    await _secure.delete(key: _kUsername);
    await _secure.delete(key: _kToken);
  }
}
