import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, [this.statusCode = 0]);
  @override
  String toString() => message;
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const _tokenKey = 'ahlou_token';
  static const _baseUrlKey = 'ahlou_base_url';

  String _token = '';
  String _baseUrl = _defaultBaseUrl();

  static String _defaultBaseUrl() {
    return 'https://ahlou-suna-api.onrender.com/api.php';
  }

  String get token => _token;
  String get baseUrl => _baseUrl;
  bool get hasToken => _token.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey) ?? '';
    _baseUrl = prefs.getString(_baseUrlKey) ?? _defaultBaseUrl();
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = url.trim().replaceAll(RegExp(r'/$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, _baseUrl);
  }

  Future<void> setToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearSession() async {
    _token = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Uri buildAuthorizedUri(String route, [Map<String, String>? query]) {
    final params = <String, String>{'route': route, 'token': _token};
    if (query != null) params.addAll(query);
    return Uri.parse(_baseUrl).replace(queryParameters: params);
  }

  Uri _buildUri(String route, [Map<String, String>? query]) {
    final params = <String, String>{'route': route};
    if (query != null) {
      query.forEach((k, v) {
        if (v.isNotEmpty) params[k] = v;
      });
    }
    return Uri.parse(_baseUrl).replace(queryParameters: params);
  }

  Map<String, String> _headers({bool jsonBody = false}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (_token.isNotEmpty) h['Authorization'] = 'Bearer $_token';
    if (jsonBody) h['Content-Type'] = 'application/json';
    return h;
  }

  Future<Map<String, dynamic>> get(String route, [Map<String, String>? query]) async {
    final res = await http.get(_buildUri(route, query), headers: _headers()).timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  Future<Map<String, dynamic>> post(String route, [Map<String, dynamic>? body]) async {
    final res = await http
        .post(_buildUri(route), headers: _headers(jsonBody: true), body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  Future<Map<String, dynamic>> put(String route, Map<String, dynamic> body) async {
    final res = await http
        .put(_buildUri(route), headers: _headers(jsonBody: true), body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  Future<Map<String, dynamic>> delete(String route) async {
    final res = await http
        .delete(_buildUri(route), headers: _headers())
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  Map<String, dynamic> _decode(http.Response res) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Réponse invalide du serveur (HTTP ${res.statusCode}).', res.statusCode);
    }
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw ApiException((data['error'] ?? 'Erreur serveur').toString(), res.statusCode);
    }
    return data;
  }
}
