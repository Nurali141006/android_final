import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens other apps: the phone dialer, maps and the Clothing Store shop app.
abstract final class Launcher {
  /// Opens the dialer with [phone] ("+81 965-431-3024" -> tel:+819654313024).
  static Future<bool> call(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return Future.value(false);
    return _open(Uri(scheme: 'tel', path: digits));
  }

  /// Opens turn-by-turn directions to [to] in Google Maps
  /// (or in the browser when the app is not installed).
  static Future<bool> route(LatLng to) => _open(
        Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': '${to.latitude},${to.longitude}',
          'travelmode': 'driving',
        }),
      );

  /// Opens the product in the shop app by its deep link.
  /// Returns false when the shop app is not installed.
  static Future<bool> storeProduct(int productId) =>
      _open(Uri.parse('narxoz://store/product/$productId'));

  static Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
