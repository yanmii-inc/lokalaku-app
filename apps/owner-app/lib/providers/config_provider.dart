// Config provider (TASK-MOB-001 AC2): fetch config with cached fallback.
// No service URL or key is ever hardcoded (PRD §4.3).
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../services/http_api_client.dart';
import '../services/rust_api_client.dart';
import '../services/shared_prefs_storage.dart';

/// Base URL the app fetches /config from. Overridden per environment.
const String kConfigBaseUrl = String.fromEnvironment(
  'LOKALAKU_CONFIG_URL',
  defaultValue: 'https://config.lokalaku.example',
);

final apiClientProvider = Provider<HttpApiClient>((ref) => HttpApiClient());

/// Runtime bearer token issued by the Rust auth gateway. Tests and local
/// smoke runs can seed it without coupling repositories to an auth SDK.
final rustSessionTokenProvider = StateProvider<String?>(
  (ref) => const String.fromEnvironment('LOKALAKU_SESSION_TOKEN').isEmpty
      ? null
      : const String.fromEnvironment('LOKALAKU_SESSION_TOKEN'),
);

final rustApiClientProvider = Provider<RustApiClient?>((ref) {
  final baseUrl = ref.watch(configProvider).valueOrNull?.ownedApiBaseUrl;
  if (baseUrl == null || baseUrl.isEmpty) return null;
  final token = ref.watch(rustSessionTokenProvider);
  return RustApiClient(baseUrl: baseUrl, token: () => token);
});

final storageProvider = FutureProvider<Storage>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return SharedPrefsStorage(prefs);
});

final configProvider = FutureProvider<AppConfig>((ref) async {
  final api = ref.watch(apiClientProvider);
  final storage = await ref.watch(storageProvider.future);

  try {
    final json = await api.getJson('$kConfigBaseUrl/config');
    final config = AppConfig.fromJson(json);
    await storage.write('config.cache', jsonEncode(config.toJson()));
    return config;
  } catch (_) {
    final cached = await storage.read('config.cache');
    if (cached == null) rethrow;
    return AppConfig.fromJson(
      Map<String, dynamic>.from(jsonDecode(cached) as Map<dynamic, dynamic>),
    );
  }
});
