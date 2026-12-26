// Local development bypasses the magic link in favor of POST /auth/dev-login,
// including release wasm web builds served from localhost.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lokalaku/auth/auth_controller.dart';
import 'package:lokalaku/auth/auth_gateway.dart';

void main() {
  test('loopback API base uses dev-login and signs in immediately', () async {
    late http.Request captured;
    final gateway = RustAuthGateway(
      baseUrl: 'http://127.0.0.1:8080/api/v1',
      onToken: (_, _) {},
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'token': 'session-token',
            'user': {'id': 'user-1'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final controller = AuthController(
      gateway: gateway,
      redirectOrigin: 'https://app.lokalaku.test',
    );
    addTearDown(controller.dispose);

    await controller.sendMagicLink('owner@local.test');
    await Future<void>.delayed(Duration.zero);

    expect(captured.url.path, '/api/v1/auth/dev-login');
    expect(controller.state, isA<Authenticated>());
    expect((controller.state as Authenticated).userId, 'user-1');
  });

  test('localhost and IPv6 loopback hosts also use dev-login', () async {
    for (final baseUrl in ['http://localhost:8080/api/v1', 'http://[::1]:8080/api/v1']) {
      late Uri captured;
      final gateway = RustAuthGateway(
        baseUrl: baseUrl,
        onToken: (_, _) {},
        client: MockClient((request) async {
          captured = request.url;
          return http.Response('{"token":"t","user":{"id":"u"}}', 200);
        }),
      );
      await gateway.sendMagicLink('owner@local.test', redirectTo: 'https://app.test/cb');
      expect(captured.path, '/api/v1/auth/dev-login', reason: baseUrl);
    }
  });

  test('non-local API base still sends the magic link', () async {
    late http.Request captured;
    final gateway = RustAuthGateway(
      baseUrl: 'https://api.lokalaku.test/api/v1',
      onToken: (_, _) {},
      client: MockClient((request) async {
        captured = request;
        return http.Response('{"ok":true}', 200);
      }),
    );
    final controller = AuthController(
      gateway: gateway,
      redirectOrigin: 'https://app.lokalaku.test',
    );
    addTearDown(controller.dispose);

    await controller.sendMagicLink('owner@warung.id');

    expect(captured.url.path, '/api/v1/auth/magic-link');
    expect(controller.state, isA<AuthLinkSent>());
    expect(gateway.hasSession, isFalse);
  });
}
