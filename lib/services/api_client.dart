import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/env.dart';
import 'token_storage.dart';

typedef UnauthorizedHandler = Future<void> Function();

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException({required this.statusCode, required this.message});

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiUnauthorizedException extends ApiException {
  ApiUnauthorizedException({String message = 'No autorizado'})
      : super(statusCode: 401, message: message);
}

class ApiClient {
  ApiClient({
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    this.onUnauthorized,
    String? baseUrl,
  })  : _httpClient = httpClient ?? http.Client(),
        _tokenStorage = tokenStorage ?? SecureTokenStorage(),
      baseUrl = _normalizeBaseUrl(baseUrl ?? AppEnv.apiBaseUrl);

  static String _normalizeBaseUrl(String url) {
    return url.replaceFirst(RegExp(r'/+$'), '');
  }

  final http.Client _httpClient;
  final TokenStorage _tokenStorage;
  final UnauthorizedHandler? onUnauthorized;
  final String baseUrl;

  bool _handlingUnauthorized = false;

  Future<Map<String, dynamic>> login({
    required String rut,
    String? birthdate,
    String? password,
    String? vecinoId,
    String? phone,
  }) async {
    final normalizedVecinoId = vecinoId?.trim();
    final payload = <String, dynamic>{
      'rut': rut,
      if (birthdate != null && birthdate.trim().isNotEmpty)
        'birthdate': birthdate,
      if (password != null && password.trim().isNotEmpty)
        'password': password,
      if (normalizedVecinoId != null) 'vecino_id': normalizedVecinoId,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone,
    };

    final loginUrl = Uri.parse(_buildUrl('/login'));

    try {
      final response = await _httpClient.post(
        loginUrl,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        // ignore: avoid_print
        print('Status code: ${response.statusCode}');
        throw ApiException(
          statusCode: response.statusCode,
          message: _extractErrorMessage(_parseBody(response.body)),
        );
      }

      final result = _parseBody(response.body);

      if (result is! Map<String, dynamic>) {
        throw ApiException(
          statusCode: 500,
          message: 'Respuesta inesperada del login',
        );
      }

      final token = _extractToken(result);
      if (token == null || token.isEmpty) {
        throw ApiException(
          statusCode: 500,
          message: 'El backend no devolvio JWT en login',
        );
      }

      await _tokenStorage.saveToken(token);
      return result;
    } on ApiException catch (e) {
      // ignore: avoid_print
      print('Error Login: $e');
      // ignore: avoid_print
      print('Status code: ${e.statusCode}');
      rethrow;
    } catch (e) {
      // ignore: avoid_print
      print('Error Login: $e');
      rethrow;
    }
  }

  Future<void> logout() {
    return _tokenStorage.clearToken();
  }

  Future<String?> readSavedToken() {
    return _tokenStorage.readToken();
  }

  Future<dynamic> get(
    String path, {
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) {
    return request('GET', path, requiresAuth: requiresAuth, headers: headers);
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) {
    return request(
      'POST',
      path,
      body: body,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) {
    return request(
      'PATCH',
      path,
      body: body,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  Future<dynamic> delete(
    String path, {
    Object? body,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) {
    return request(
      'DELETE',
      path,
      body: body,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  Future<dynamic> request(
    String method,
    String path, {
    Object? body,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse(_buildUrl(path));
    final encodedBody = body == null ? null : jsonEncode(body);

    final requestHeaders = <String, String>{
      if (body != null) 'Content-Type': 'application/json',
      ...?headers,
    };

    if (requiresAuth) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        requestHeaders['Authorization'] = 'Bearer $token';
      }
    }

    late http.Response response;
    try {
      response = await _send(method, uri, requestHeaders, encodedBody);
    } catch (_) {
      throw ApiException(
        statusCode: 0,
        message: 'Sin conexion con el servidor',
      );
    }

    final parsedBody = _parseBody(response.body);

    if (response.statusCode == 401) {
      await _handleUnauthorized();
      throw ApiUnauthorizedException(message: _extractErrorMessage(parsedBody));
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        statusCode: response.statusCode,
        message: _extractErrorMessage(parsedBody),
      );
    }

    return parsedBody;
  }

  Future<http.Response> _send(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? encodedBody,
  ) {
    switch (method.toUpperCase()) {
      case 'GET':
        return _httpClient.get(uri, headers: headers);
      case 'POST':
        return _httpClient.post(uri, headers: headers, body: encodedBody);
      case 'PATCH':
        return _httpClient.patch(uri, headers: headers, body: encodedBody);
      case 'DELETE':
        return _httpClient.delete(uri, headers: headers, body: encodedBody);
      default:
        throw ApiException(
          statusCode: 500,
          message: 'Metodo HTTP no soportado: $method',
        );
    }
  }

  String _buildUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return '$baseUrl$normalizedPath';
  }

  dynamic _parseBody(String body) {
    if (body.trim().isEmpty) return <String, dynamic>{};

    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  String _extractErrorMessage(dynamic parsedBody) {
    if (parsedBody is Map<String, dynamic>) {
      final candidates = [
        parsedBody['error'],
        parsedBody['message'],
        parsedBody['detail'],
      ];
      for (final c in candidates) {
        if (c is String && c.trim().isNotEmpty) return c;
      }
    }

    return 'Ocurrio un error inesperado';
  }

  String? _extractToken(Map<String, dynamic> json) {
    final candidates = [
      json['token'],
      json['jwt'],
      json['accessToken'],
      json['access_token'],
      if (json['data'] is Map<String, dynamic>) ...[
        (json['data'] as Map<String, dynamic>)['token'],
        (json['data'] as Map<String, dynamic>)['jwt'],
        (json['data'] as Map<String, dynamic>)['accessToken'],
        (json['data'] as Map<String, dynamic>)['access_token'],
      ],
    ];

    for (final c in candidates) {
      if (c is String && c.trim().isNotEmpty) {
        return c;
      }
    }

    return null;
  }

  Future<void> _handleUnauthorized() async {
    if (_handlingUnauthorized) return;

    _handlingUnauthorized = true;
    try {
      await _tokenStorage.clearToken();
      if (onUnauthorized != null) {
        await onUnauthorized!();
      }
    } finally {
      _handlingUnauthorized = false;
    }
  }
}
