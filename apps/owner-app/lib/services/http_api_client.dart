// Default ApiClient implementation (TASK-MOB-001).
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException: $message';
}

class HttpApiClient {
  HttpApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> getJson(String url) async {
    final res = await _client.get(Uri.parse(url), headers: const {'accept': 'application/json'});
    if (res.statusCode != 200) {
      throw ApiException('GET $url -> ${res.statusCode}');
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw ApiException('GET $url: expected JSON object');
    }
    return decoded;
  }
}
