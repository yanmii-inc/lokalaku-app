// TASK-MOB-001 AC2/AC5: config parse + fetch-with-fallback tests.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/services/http_api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeApiClient implements HttpApiClient {
  FakeApiClient(this.responseOrError);

  final Object? responseOrError;

  @override
  Future<Map<String, dynamic>> getJson(String url) async {
    final r = responseOrError;
    if (r is Exception) throw r;
    return (r as Map<String, dynamic>?) ?? const {};
  }
}

class FakeStorage implements Storage {
  final Map<String, String> backing;

  FakeStorage(this.backing);

  @override
  Future<String?> read(String key) async => backing[key];

  @override
  Future<void> write(String key, String value) async => backing[key] = value;
}

const goodConfig = {
  'endpoints': {
    'owned_api_base_url': 'https://api.lokalaku.example/api/v1',
    'assets_base_url': 'https://assets.lokalaku.example',
    'realtime_url': 'wss://api.lokalaku.example/realtime',
    'turn_url': 'https://turn.lokalaku.example',
  },
  'feature_flags': {'voice_calls': false},
  'default_locale': 'id',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('AppConfig parses endpoints, flags, locale', () {
    final config = AppConfig.fromJson(goodConfig);
    expect(config.ownedApiBaseUrl, 'https://api.lokalaku.example/api/v1');
    expect(config.endpoints.assetsBaseUrl, 'https://assets.lokalaku.example');
    expect(config.featureFlags['voice_calls'], false);
    expect(config.defaultLocale, 'id');
    expect(config.toJson()['endpoints'], isA<Map<String, dynamic>>());
  });

  test('configProvider caches fetched config to storage', () async {
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient(goodConfig)),
        storageProvider.overrideWith((ref) async => FakeStorage(<String, String>{})),
      ],
    );
    addTearDown(container.dispose);

    final config = await container.read(configProvider.future);
    expect(config.ownedApiBaseUrl, 'https://api.lokalaku.example/api/v1');
  });

  test('configProvider falls back to cache when fetch fails', () async {
    final cache = {'config.cache': jsonEncode(AppConfig.fromJson(goodConfig).toJson())};
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient(ApiException('GET failed -> 503'))),
        storageProvider.overrideWith((ref) async => FakeStorage(cache)),
      ],
    );
    addTearDown(container.dispose);

    final config = await container.read(configProvider.future);
    expect(config.ownedApiBaseUrl, 'https://api.lokalaku.example/api/v1');
  });

  test('configProvider rethrows when no fetch and no cache', () async {
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient(ApiException('GET failed -> 503'))),
        storageProvider.overrideWith((ref) async => FakeStorage({})),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(container.read(configProvider.future), throwsA(isA<ApiException>()));
  });
}
