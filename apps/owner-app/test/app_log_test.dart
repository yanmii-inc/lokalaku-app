import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lokalaku/services/app_log.dart';
import 'package:lokalaku/services/http_api_client.dart';
import 'package:lokalaku/services/rust_api_client.dart';

void main() {
  late DebugPrintCallback originalDebugPrint;
  late List<String> logs;

  setUp(() {
    originalDebugPrint = debugPrint;
    logs = <String>[];
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) logs.add(message);
    };
  });

  tearDown(() {
    debugPrint = originalDebugPrint;
  });

  test('logNonProdError logs only when enabled and redacts sensitive params', () {
    logNonProdError(
      'calls fetch',
      'GET https://api.test/x?token=secret-value&X-Amz-Signature=sig123',
      enabled: false,
    );
    expect(logs, isEmpty);

    logNonProdError(
      'calls fetch',
      'GET https://api.test/x?token=secret-value&X-Amz-Signature=sig123',
      stackTrace: StackTrace.fromString('#0   fetchCalls (package:lokalaku/fake.dart:1:1)'),
      enabled: true,
    );
    final combined = logs.join('\n');
    expect(combined, contains('[owner-app] calls fetch:'));
    expect(combined, contains('token=<redacted>'));
    expect(combined, contains('X-Amz-Signature=<redacted>'));
    expect(combined, isNot(contains('secret-value')));
    expect(combined, isNot(contains('sig123')));
    expect(combined, contains('fetchCalls'));
  });

  test('ErrorLogProviderObserver captures failing providers when enabled', () async {
    final failingProvider = FutureProvider<void>(
      name: 'callLogTestProvider',
      (ref) async => throw StateError('boom'),
    );

    final disabledContainer = ProviderContainer(
      observers: const [ErrorLogProviderObserver(enabled: false)],
    );
    addTearDown(disabledContainer.dispose);
    await expectLater(disabledContainer.read(failingProvider.future), throwsStateError);
    expect(logs, isEmpty);

    final enabledContainer = ProviderContainer(
      observers: const [ErrorLogProviderObserver(enabled: true)],
    );
    addTearDown(enabledContainer.dispose);
    await expectLater(enabledContainer.read(failingProvider.future), throwsStateError);
    final combined = logs.join('\n');
    expect(combined, contains('provider callLogTestProvider failed'));
    expect(combined, contains('Bad state: boom'));
  });

  test('RustApiClient logs path and status without query tokens or bearer headers', () async {
    final api = RustApiClient(
      baseUrl: 'https://api.test/api/v1',
      token: () => 'bearer-secret',
      client: MockClient((_) async => http.Response('{"error":"db_failed"}', 500)),
    );

    await expectLater(
      api.get('/businesses/biz-1/calls', query: {'token': 'query-secret'}),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
    );
    final combined = logs.join('\n');
    expect(combined, contains('API GET /api/v1/businesses/biz-1/calls'));
    expect(combined, contains('HTTP 500: {"error":"db_failed"}'));
    expect(combined, isNot(contains('query-secret')));
    expect(combined, isNot(contains('bearer-secret')));
  });
}
