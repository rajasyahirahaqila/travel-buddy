import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

// An error from the Travel Buddy API, in the format
// { "error": { "code": "...", "message": "..." } }.
class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  ApiException(this.statusCode, this.code, this.message);

  @override
  String toString() => message;
}

// Calls the in-house Travel Buddy API with the user's Firebase ID token.
//
// Base URL: --dart-define=API_BASE_URL=https://... at build time.
// On the iOS Simulator the local API is http://localhost:3000.
class ApiClient {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  // Render's free plan sleeps when idle; the first request can take about
  // a minute to wake it up.
  static const Duration timeout = Duration(seconds: 60);

  static Future<Map<String, String>> _headers() async {
    final token = await AuthService.getIdToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  static Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: query);

  static Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send(() async => http.get(_uri(path, query), headers: await _headers()));

  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) =>
      _send(() async => http.post(
            _uri(path),
            headers: await _headers(),
            body: jsonEncode(body ?? {}),
          ));

  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _send(() async => http.put(_uri(path), headers: await _headers(), body: jsonEncode(body)));

  static Future<Map<String, dynamic>> delete(String path) =>
      _send(() async => http.delete(_uri(path), headers: await _headers()));

  static Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw ApiException(0, 'TIMEOUT', 'The server took too long to respond. Please try again.');
    } on SocketException {
      throw ApiException(0, 'NETWORK', 'Cannot reach the Travel Buddy server. Check your connection.');
    } on http.ClientException {
      throw ApiException(0, 'NETWORK', 'Cannot reach the Travel Buddy server. Check your connection.');
    }

    Map<String, dynamic> data = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } on FormatException {
        // Not JSON (e.g. a proxy error page); handled below.
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    final error = data['error'];
    if (error is Map) {
      throw ApiException(
        response.statusCode,
        '${error['code'] ?? 'ERROR'}',
        '${error['message'] ?? 'Something went wrong. Please try again.'}',
      );
    }
    throw ApiException(
      response.statusCode,
      'HTTP_${response.statusCode}',
      'Something went wrong (HTTP ${response.statusCode}). Please try again.',
    );
  }
}
