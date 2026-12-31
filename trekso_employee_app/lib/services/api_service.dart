import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:trekso_employee_app/core/api_config.dart';

/// Error raised by the API layer with user-safe messaging.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.validationErrors = const <String, List<String>>{},
    this.isNetworkError = false,
    this.isTimeout = false,
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> validationErrors;
  final bool isNetworkError;
  final bool isTimeout;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isValidationError => statusCode == 422;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  /// User-friendly message without technical details.
  String get userMessage {
    if (isTimeout) {
      return 'The request timed out. Please check your connection and try again.';
    }
    if (isNetworkError) {
      return 'Unable to connect to the server. Please check your internet connection.';
    }
    if (isUnauthorized) {
      return message.isNotEmpty
          ? message
          : 'Your session has expired. Please log in again.';
    }
    if (isForbidden) {
      return 'You do not have permission to access this resource.';
    }
    if (isValidationError) {
      for (final List<String> messages in validationErrors.values) {
        if (messages.isNotEmpty) {
          return messages.first;
        }
      }
      return message.isNotEmpty
          ? message
          : 'Please check the entered details and try again.';
    }
    if (isServerError) {
      return 'The server encountered an error. Please try again later.';
    }
    return message.isNotEmpty
        ? message
        : 'Something went wrong. Please try again.';
  }

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, message: $message)';
}

/// Reusable HTTP transport for the Trekso Laravel API.
class ApiService {
  ApiService({http.Client? client, String? baseUrl, Duration? timeout})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? ApiConfig.baseUrl,
      _timeout = timeout ?? ApiConfig.requestTimeout;

  final http.Client _client;
  final String _baseUrl;
  final Duration _timeout;

  Future<Map<String, dynamic>> get(String path, {String? token}) {
    final Uri uri = _buildUri(path);
    return _send(() => _client.get(uri, headers: _headers(token: token)));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    final Uri uri = _buildUri(path);
    return _send(
      () => _client.post(
        uri,
        headers: _headers(token: token, hasJsonBody: body != null),
        body: body == null ? null : jsonEncode(body),
      ),
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    required Map<String, dynamic> body,
    String? token,
  }) {
    final Uri uri = _buildUri(path);
    return _send(
      () => _client.put(
        uri,
        headers: _headers(token: token, hasJsonBody: true),
        body: jsonEncode(body),
      ),
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    required Map<String, dynamic> body,
    String? token,
  }) {
    final Uri uri = _buildUri(path);
    return _send(
      () => _client.patch(
        uri,
        headers: _headers(token: token, hasJsonBody: true),
        body: jsonEncode(body),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(String path, {String? token}) {
    final Uri uri = _buildUri(path);
    return _send(() => _client.delete(uri, headers: _headers(token: token)));
  }

  Uri _buildUri(String path) {
    final String normalizedBase = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    final String normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedBase$normalizedPath');
  }

  Map<String, String> _headers({String? token, bool hasJsonBody = false}) {
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/json',
    };

    if (hasJsonBody) {
      headers['Content-Type'] = 'application/json';
    }

    final String? trimmedToken = token?.trim();
    if (trimmedToken != null && trimmedToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $trimmedToken';
    }

    return headers;
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    late final http.Response response;

    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(message: 'Request timed out.', isTimeout: true);
    } on http.ClientException {
      throw const ApiException(
        message: 'Network request failed.',
        isNetworkError: true,
      );
    } catch (_) {
      throw const ApiException(
        message: 'Network request failed.',
        isNetworkError: true,
      );
    }

    final dynamic decoded = _tryDecode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      throw ApiException(
        message: 'Received an unexpected response from the server.',
        statusCode: response.statusCode,
      );
    }

    final Map<String, dynamic> errorBody = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : const <String, dynamic>{};

    throw ApiException(
      message: _extractMessage(errorBody, response.statusCode),
      statusCode: response.statusCode,
      validationErrors: _extractValidationErrors(errorBody['errors']),
    );
  }

  static dynamic _tryDecode(String body) {
    if (body.trim().isEmpty) {
      return null;
    }
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  static String _extractMessage(Map<String, dynamic> body, int statusCode) {
    final dynamic rawMessage = body['message'];
    if (rawMessage is String && rawMessage.trim().isNotEmpty) {
      return rawMessage.trim();
    }

    switch (statusCode) {
      case 401:
        return 'Unauthenticated.';
      case 403:
        return 'Forbidden.';
      case 404:
        return 'Resource not found.';
      case 422:
        return 'Validation failed.';
      default:
        return statusCode >= 500 ? 'Internal server error.' : 'Request failed.';
    }
  }

  static Map<String, List<String>> _extractValidationErrors(dynamic raw) {
    if (raw is! Map) {
      return const <String, List<String>>{};
    }

    final Map<String, List<String>> result = <String, List<String>>{};

    raw.forEach((dynamic key, dynamic value) {
      final String field = key.toString();
      if (value is List) {
        final List<String> messages = value
            .map((dynamic item) => item.toString().trim())
            .where((String item) => item.isNotEmpty)
            .toList();
        if (messages.isNotEmpty) {
          result[field] = messages;
        }
      } else if (value is String && value.trim().isNotEmpty) {
        result[field] = <String>[value.trim()];
      }
    });

    return result;
  }
}
