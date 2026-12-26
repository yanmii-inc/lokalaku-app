import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_log.dart';
import 'http_api_client.dart';

/// Small client for the owned Rust API. Repositories pass a token getter so
/// auth state stays outside the data layer and can be replaced in tests.
class RustApiClient {
  RustApiClient({required String baseUrl, this.token, http.Client? client})
    : _baseUrl = baseUrl.replaceFirst(RegExp(r'/$'), ''),
      _client = client ?? http.Client();

  final String _baseUrl;
  final String? Function()? token;
  final http.Client _client;

  String get baseUrl => _baseUrl;

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? body}) =>
      _send('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) => _send('DELETE', path, query: query, body: body);

  /// PUTs raw bytes to [url]. Presigned S3 URLs are self-authenticating and
  /// reject requests that also carry our session bearer token ("only one auth
  /// mechanism allowed"), so the Authorization header is only sent when
  /// [withAuth] is true (the API's own upload proxy route).
  Future<void> putBytes(
    String url,
    List<int> bytes, {
    bool withAuth = false,
    String contentType = 'image/jpeg',
  }) async {
    final headers = <String, String>{'content-type': contentType};
    if (withAuth) {
      final value = token?.call();
      if (value != null && value.isNotEmpty) {
        headers['authorization'] = 'Bearer $value';
      }
    }
    final parsed = Uri.parse(url);
    final http.Response response;
    try {
      response = await _client.put(parsed, headers: headers, body: bytes);
    } catch (error, stackTrace) {
      logNonProdError('API PUT ${parsed.path}', error, stackTrace: stackTrace);
      rethrow;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      logNonProdError('API PUT ${parsed.path}', 'HTTP ${response.statusCode}: ${response.body}');
      throw ApiException(
        'PUT $url -> ${response.statusCode}: ${response.body}',
        statusCode: response.statusCode,
      );
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final safeTarget = '$method ${uri.path}';
    final headers = <String, String>{
      'accept': 'application/json',
      'content-type': 'application/json',
    };
    final value = token?.call();
    if (value != null && value.isNotEmpty) {
      headers['authorization'] = 'Bearer $value';
    }
    final encoded = body == null ? null : jsonEncode(body);
    try {
      final response = switch (method) {
        'GET' => await _client.get(uri, headers: headers),
        'POST' => await _client.post(uri, headers: headers, body: encoded),
        'PATCH' => await _client.patch(uri, headers: headers, body: encoded),
        'DELETE' => await _client.delete(uri, headers: headers, body: encoded),
        _ => throw ApiException('unsupported Rust API method $method'),
      };
      if (response.statusCode < 200 || response.statusCode >= 300) {
        logNonProdError('API $safeTarget', 'HTTP ${response.statusCode}: ${response.body}');
        throw ApiException(
          '$method $uri -> ${response.statusCode}: ${response.body}',
          statusCode: response.statusCode,
        );
      }
      if (response.body.trim().isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        logNonProdError('API $safeTarget', 'expected JSON object');
        throw ApiException('$method $uri: expected JSON object');
      }
      return Map<String, dynamic>.from(decoded);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      logNonProdError('API $safeTarget', error, stackTrace: stackTrace);
      rethrow;
    }
  }
}
