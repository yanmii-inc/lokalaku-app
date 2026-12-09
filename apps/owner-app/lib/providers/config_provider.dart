// Config provider (TASK-MOB-001 AC2): fetch config with cached fallback.
// No Supabase URL or key is ever hardcoded (PRD §4.3).
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../services/http_api_client.dart';
import '../services/shared_prefs_storage.dart';

/// Base URL the app fetches /config from. Overridden per environment; never a
/// Supabase URL (those arrive inside the config payload itself).
const String kConfigBaseUrl = String.fromEnvironment(
  'LOKALAKU_CONFIG_URL',
  defaultValue: 'https://config.lokalaku.example',
);

final apiClientProvider = Provider<HttpApiClient>((ref) => HttpApiClient());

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
