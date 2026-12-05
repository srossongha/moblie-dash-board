import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';

/// Typed API error carrying the HTTP status code and readable message.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Thin HTTP client that talks exclusively to the Nuxt Cloudflare Worker API.
class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl})
    : _httpClient = httpClient ?? http.Client(),
      _baseUrl = AppConfig.normalizeBaseUrl(
        baseUrl ?? AppConfig.defaultBaseUrl,
      );

  static const _timeout = Duration(seconds: 15);

  final http.Client _httpClient;
  String _baseUrl;
  String? _token;
  void Function()? onUnauthorized;

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String baseUrl) {
    _baseUrl = AppConfig.normalizeBaseUrl(baseUrl);
  }

  void setToken(String? token) {
    final trimmed = token?.trim();
    _token = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  Future<Map<String, dynamic>> getJsonMap(
    String path, {
    Map<String, String>? query,
  }) async {
    final decoded = await _requestJson('GET', path, query: query);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(500, 'Expected JSON object from server');
    }
    return decoded;
  }

  Future<List<dynamic>> getJsonList(
    String path, {
    Map<String, String>? query,
  }) async {
    final decoded = await _requestJson('GET', path, query: query);
    if (decoded is! List<dynamic>) {
      throw const ApiException(500, 'Expected JSON array from server');
    }
    return decoded;
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? body,
    bool skipUnauthorizedCallback = false,
  }) async {
    final decoded = await _requestJson(
      'POST',
      path,
      body: body,
      skipUnauthorizedCallback: skipUnauthorizedCallback,
    );
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return <String, dynamic>{'ok': true};
  }

  Future<Map<String, dynamic>> patchJson(String path, {Object? body}) async {
    final decoded = await _requestJson('PATCH', path, body: body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return <String, dynamic>{'ok': true};
  }

  Future<void> delete(String path) async {
    await _requestJson('DELETE', path);
  }

  Uri _buildUri(String path, Map<String, String>? query) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final parsed = Uri.parse('$_baseUrl$normalizedPath');
    if (query == null || query.isEmpty) {
      return parsed;
    }
    return parsed.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool hasBody = false}) {
    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
    };
    if (hasBody) {
      headers[HttpHeaders.contentTypeHeader] =
          'application/json; charset=UTF-8';
    }
    if (_token != null) {
      headers[HttpHeaders.authorizationHeader] = 'Bearer $_token';
    }
    return headers;
  }

  Future<dynamic> _requestJson(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool skipUnauthorizedCallback = false,
  }) async {
    final uri = _buildUri(path, query);
    final encodedBody = body == null ? null : jsonEncode(body);
    final headers = _headers(hasBody: encodedBody != null);

    late http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _httpClient
              .get(uri, headers: headers)
              .timeout(_timeout);
        case 'POST':
          response = await _httpClient
              .post(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'PATCH':
          response = await _httpClient
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        case 'DELETE':
          response = await _httpClient
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
        default:
          throw ApiException(400, 'Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        408,
        'Request timed out. Check your connection.',
      );
    } on SocketException {
      throw const ApiException(
        503,
        'Cannot reach the server. Check your internet connection.',
      );
    } on HttpException catch (err) {
      throw ApiException(503, err.message);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.trim().isEmpty) {
        return <String, dynamic>{};
      }
      return jsonDecode(response.body);
    }

    if (response.statusCode == 401 && !skipUnauthorizedCallback) {
      onUnauthorized?.call();
    }

    throw ApiException(
      response.statusCode,
      _extractErrorMessage(response.body, response.statusCode),
    );
  }

  String _extractErrorMessage(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final message =
            decoded['message'] as String? ??
            decoded['statusMessage'] as String?;
        if (message != null && message.trim().isNotEmpty) {
          return message.trim();
        }
      }
    } catch (_) {
      // Fall back to status-based message below.
    }

    if (statusCode == 401) {
      return 'Session expired. Please sign in again.';
    }
    if (statusCode == 403) {
      return 'Admin permission required.';
    }
    return 'Request failed ($statusCode)';
  }
}
