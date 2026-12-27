import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static final ApiClient instance = ApiClient._internal();
  ApiClient._internal();

  static const _configuredUrl = String.fromEnvironment('POS_API_URL');
  static const _timeout = Duration(seconds: 12);

  String get baseUrl {
    if (_configuredUrl.isNotEmpty)
      return _configuredUrl.replaceFirst(RegExp(r'/+$'), '');
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080/api/v1';
    }
    return 'http://localhost:8080/api/v1';
  }

  String? authToken;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    authToken = prefs.getString('pos_auth_token');
  }

  Future<void> setToken(String token) async {
    authToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pos_auth_token', token);
  }

  Future<void> clearToken() async {
    authToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pos_auth_token');
  }

  Map<String, String> get headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? queryParams,
  }) async {
    final uri = Uri.parse(
      '$baseUrl$endpoint',
    ).replace(queryParameters: queryParams);
    print('🌐 [API GET] $uri\nHeaders: $headers');
    try {
      final response = await http.get(uri, headers: headers).timeout(_timeout);
      print(
          '📥 [API Response ${response.statusCode}] $uri\nBody: ${response.body}');
      return _handleResponse(response);
    } catch (e, st) {
      print('❌ [API ERROR GET] $uri\nError: $e\nStackTrace: $st');
      rethrow;
    }
  }

  Future<dynamic> post(String endpoint,
      {dynamic body, bool authenticated = true}) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final reqHeaders = authenticated
        ? headers
        : {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          };
    print('🚀 [API POST] $uri\nHeaders: $reqHeaders\nBody: $body');
    try {
      final response = await http
          .post(uri,
              headers: reqHeaders, body: body == null ? null : jsonEncode(body))
          .timeout(_timeout);
      print(
          '📥 [API Response ${response.statusCode}] $uri\nBody: ${response.body}');
      return _handleResponse(response);
    } catch (e, st) {
      print('❌ [API ERROR POST] $uri\nError: $e\nStackTrace: $st');
      rethrow;
    }
  }

  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    print('📝 [API PUT] $uri\nHeaders: $headers\nBody: $body');
    try {
      final response = await http
          .put(uri, headers: headers, body: jsonEncode(body))
          .timeout(_timeout);
      print(
          '📥 [API Response ${response.statusCode}] $uri\nBody: ${response.body}');
      return _handleResponse(response);
    } catch (e, st) {
      print('❌ [API ERROR PUT] $uri\nError: $e\nStackTrace: $st');
      rethrow;
    }
  }

  Future<dynamic> patch(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    print('✏️ [API PATCH] $uri\nHeaders: $headers\nBody: $body');
    try {
      final response = await http
          .patch(uri, headers: headers, body: jsonEncode(body))
          .timeout(_timeout);
      print(
          '📥 [API Response ${response.statusCode}] $uri\nBody: ${response.body}');
      return _handleResponse(response);
    } catch (e, st) {
      print('❌ [API ERROR PATCH] $uri\nError: $e\nStackTrace: $st');
      rethrow;
    }
  }

  Future<dynamic> delete(String endpoint) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    print('🗑️ [API DELETE] $uri\nHeaders: $headers');
    try {
      final response =
          await http.delete(uri, headers: headers).timeout(_timeout);
      print(
          '📥 [API Response ${response.statusCode}] $uri\nBody: ${response.body}');
      return _handleResponse(response);
    } catch (e, st) {
      print('❌ [API ERROR DELETE] $uri\nError: $e\nStackTrace: $st');
      rethrow;
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      try {
        return jsonDecode(response.body);
      } catch (_) {
        return response.body;
      }
    } else {
      throw ApiException(response.statusCode, response.body);
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() {
    try {
      final decoded = jsonDecode(message);
      if (decoded is Map) {
        final err = decoded['message'] ?? decoded['error'] ?? decoded['detail'];
        if (err != null) return 'Server error (HTTP $statusCode): $err';
      }
    } catch (_) {}
    if (message.trim().isNotEmpty && message.length < 150) {
      return 'Server error (HTTP $statusCode): $message';
    }
    return 'Server request failed (HTTP $statusCode).';
  }
}
