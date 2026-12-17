import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
import '../services/storage_service.dart';

/// Login session. The access token lives in flutter_secure_storage
/// (encrypted Keystore / Keychain), never in plain SharedPreferences.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._storage);

  final ApiService _api;
  final StorageService _storage;

  String? _username;
  String? _token;
  bool _busy = false;
  String? _error;

  bool get isLoggedIn => _token != null;
  String? get username => _username;
  bool get busy => _busy;
  String? get error => _error;

  /// Masked token for display, e.g. "eyJhbGci…x9Q".
  String get maskedToken {
    final t = _token;
    if (t == null || t.length < 12) return '—';
    return '${t.substring(0, 8)}…${t.substring(t.length - 4)}';
  }

  /// Restores the session from secure storage on app start.
  Future<void> restore() async {
    try {
      _token = await _storage.readToken();
      _username = await _storage.readUsername();
    } catch (_) {
      _token = null; // keystore may be unavailable — just stay logged out
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final token = await _api.login(username, password);
      await _storage.saveSession(username: username.trim(), token: token);
      _token = token;
      _username = username.trim();
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _storage.clearSession();
    _token = null;
    _username = null;
    notifyListeners();
  }
}
