import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/constants/app_config.dart';
import 'auth_session.dart';

/// Error legible para mostrar al usuario.
class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.statusCode, this.details});

  final String message;

  /// Código del backend, por ejemplo `OUTSIDE_LA_PAZ`, `DUPLICATE` o `TOO_FAR`.
  final String? code;
  final int? statusCode;

  /// Datos extra del error (por ejemplo el reporte duplicado).
  final Map<String, dynamic>? details;

  @override
  String toString() => message;
}

/// Cliente HTTP mínimo: JSON, tiempo límite y manejo de errores.
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String baseUrl;

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool json = false}) {
    final token = AuthSession.token;
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) {
    return _send(() => _client.get(_uri(path, query), headers: _headers()));
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) {
    return _send(() => _client.post(
          _uri(path),
          headers: _headers(json: true),
          body: jsonEncode(body),
        ));
  }

  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) {
    return _send(() => _client.patch(
          _uri(path),
          headers: _headers(json: true),
          body: jsonEncode(body ?? <String, dynamic>{}),
        ));
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(AppConfig.requestTimeout);
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado en responder. Intenta de nuevo.',
      );
    } on SocketException {
      throw const ApiException(
        'No se pudo conectar con el servidor. Revisa tu conexión.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No se pudo conectar con el servidor. Revisa tu conexión.',
      );
    }

    dynamic decoded;
    try {
      final text = utf8.decode(response.bodyBytes);
      decoded = text.isEmpty ? null : jsonDecode(text);
    } on FormatException {
      throw ApiException(
        'Respuesta inválida del servidor.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 401) {
      // Token vencido o cuenta desactivada: se vuelve a la pantalla de login.
      AuthSession.expire();
    }

    if (response.statusCode >= 400) {
      String message = 'Error del servidor (${response.statusCode}).';
      String? code;
      Map<String, dynamic>? details;
      if (decoded is Map<String, dynamic> && decoded['error'] is Map) {
        final error = decoded['error'] as Map;
        message = (error['message'] as String?) ?? message;
        final raw = error['details'];
        if (raw is Map) {
          details = Map<String, dynamic>.from(raw);
          code = details['code'] as String?;
        }
      }
      throw ApiException(
        message,
        code: code,
        statusCode: response.statusCode,
        details: details,
      );
    }

    if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
      return decoded['data'];
    }
    return decoded;
  }
}
