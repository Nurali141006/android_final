import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/customer.dart';
import '../models/delivery_order.dart';
import '../models/store_catalog.dart';

/// Thrown when the API cannot be reached or returns bad data.
class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Thin REST client for https://dummyjson.com.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://dummyjson.com';
  static const Duration _timeout = Duration(seconds: 15);
  static const String _userFields = 'firstName,lastName,phone,image';
  static const String _productFields = 'title,price,category,thumbnail';

  final http.Client _client;
  StoreCatalog? _catalog;

  /// Clothes sold in the shop app: GET /products, loaded once.
  Future<StoreCatalog> _loadCatalog() async {
    final cached = _catalog;
    if (cached != null) return cached;
    final body = await _get(
      Uri.parse('$_baseUrl/products?limit=0&select=$_productFields'),
    );
    final products = body['products'];
    if (products is! List) {
      throw const ApiException('Не удалось прочитать ответ сервера.');
    }
    final catalog = StoreCatalog.fromJson(products);
    if (catalog.isEmpty) {
      throw const ApiException('Каталог магазина пуст.');
    }
    return _catalog = catalog;
  }

  /// Orders available for delivery: GET /carts joined with GET /users and
  /// the store catalog (all requests run in parallel).
  Future<List<DeliveryOrder>> fetchOrders({int limit = 30}) async {
    final results = await Future.wait<Object>([
      _get(Uri.parse('$_baseUrl/carts?limit=$limit')),
      _get(Uri.parse('$_baseUrl/users?limit=0&select=$_userFields')),
      _loadCatalog(),
    ]);
    final carts = (results[0] as Map<String, dynamic>)['carts'];
    final users = (results[1] as Map<String, dynamic>)['users'];
    final catalog = results[2] as StoreCatalog;
    if (carts is! List || users is! List) {
      throw const ApiException('Не удалось прочитать ответ сервера.');
    }
    final customers = {
      for (final u in users.whereType<Map<String, dynamic>>())
        (u['id'] as num?)?.toInt() ?? 0: Customer.fromJson(u),
    };
    return carts.whereType<Map<String, dynamic>>().map((cart) {
      final userId = (cart['userId'] as num?)?.toInt() ?? 0;
      return DeliveryOrder.fromApi(
        cart,
        customers[userId] ?? Customer.unknown(userId),
        catalog,
      );
    }).toList(growable: false);
  }

  /// One order: GET /carts/{id} + GET /users/{userId} + the catalog.
  /// Used by deep links.
  Future<DeliveryOrder> fetchOrder(int id) async {
    final cart = await _get(Uri.parse('$_baseUrl/carts/$id'));
    final catalog = await _loadCatalog();
    final userId = (cart['userId'] as num?)?.toInt() ?? 0;
    Customer customer;
    try {
      customer = Customer.fromJson(
        await _get(Uri.parse('$_baseUrl/users/$userId?select=$_userFields')),
      );
    } on ApiException {
      customer = Customer.unknown(userId); // the order itself is still usable
    }
    return DeliveryOrder.fromApi(cart, customer, catalog);
  }

  /// POST /auth/login — returns an access token (stored in secure storage).
  /// Demo credentials: emilys / emilyspass
  Future<String> login(String username, String password) async {
    final body = await _getMap(
      () => _client.post(
        Uri.parse('$_baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username.trim(),
          'password': password,
          'expiresInMins': 60,
        }),
      ),
      notFoundMessage: 'Неверный логин или пароль.',
    );
    final token = body['accessToken'];
    if (token is! String) throw const ApiException('Не удалось войти.');
    return token;
  }

  Future<Map<String, dynamic>> _get(Uri uri) =>
      _getMap(() => _client.get(uri), notFoundMessage: 'Заказ не найден.');

  Future<Map<String, dynamic>> _getMap(
    Future<http.Response> Function() request, {
    required String notFoundMessage,
  }) async {
    final body = await _send(request, notFoundMessage: notFoundMessage);
    if (body is! Map<String, dynamic>) {
      throw const ApiException('Не удалось прочитать ответ сервера.');
    }
    return body;
  }

  /// Sends the request and returns decoded JSON (a Map or a List).
  Future<Object?> _send(
    Future<http.Response> Function() request, {
    required String notFoundMessage,
  }) async {
    try {
      final response = await request().timeout(_timeout);
      if (response.statusCode == 400 || response.statusCode == 401) {
        throw ApiException(notFoundMessage);
      }
      if (response.statusCode == 404) {
        throw ApiException(notFoundMessage);
      }
      if (response.statusCode != 200) {
        throw ApiException('Ошибка сервера (${response.statusCode}).');
      }
      return jsonDecode(response.body);
    } on SocketException {
      throw const ApiException('Нет подключения к интернету.');
    } on TimeoutException {
      throw const ApiException('Сервер не отвечает. Попробуйте ещё раз.');
    } on http.ClientException {
      throw const ApiException('Нет подключения к интернету.');
    } on FormatException {
      throw const ApiException('Не удалось прочитать ответ сервера.');
    }
  }
}
