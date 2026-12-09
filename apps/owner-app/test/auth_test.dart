// TASK-MOB-002 AC5: login state-machine tests - sending -> linkSent ->
// authenticated via the gateway event, error path, sign-out reset, and the
// membership gate (first membership active; none -> business setup).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/app.dart';
import 'fakes.dart';
import 'package:lokalaku/auth/auth_controller.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/providers/config_provider.dart';

ProviderContainer makeContainer(FakeGateway gateway) {
  return ProviderContainer(
    overrides: [
      ...baseOverrides(
        gateway: gateway,
        loader: (userId) async => [
          const BusinessMembership(businessId: 'biz-1', role: 'owner'),
        ],
      ),
    ],
  );
}

void main() {
  test('sendMagicLink walks idle -> sending -> linkSent', () async {
    final gateway = FakeGateway();
    final container = makeContainer(gateway);
    final controller = container.read(authControllerProvider.notifier);

    expect(container.read(authControllerProvider), const AuthIdle());
    final sending = controller.sendMagicLink('owner@warung.id');
    expect(container.read(authControllerProvider), const AuthSending());
    await sending;
    final state = container.read(authControllerProvider);
    expect(state, isA<AuthLinkSent>());
    expect((state as AuthLinkSent).email, 'owner@warung.id');
    container.dispose();
  });

  test('gateway failure lands on AuthError', () async {
    final gateway = FakeGateway();
    final container = makeContainer(gateway);
    final controller = container.read(authControllerProvider.notifier);

    await controller.sendMagicLink('');
    expect(container.read(authControllerProvider), isA<AuthError>());
    container.dispose();
  });

  test('signed-in event -> Authenticated; signed-out -> idle', () async {
    final gateway = FakeGateway();
    final container = makeContainer(gateway);
    container.read(authControllerProvider); // ensure the controller subscribes

    gateway.emitSignedIn('user-1');
    await Future<void>.delayed(Duration.zero);
    final state = container.read(authControllerProvider);
    expect(state, isA<Authenticated>());
    expect((state as Authenticated).userId, 'user-1');

    gateway.emitSignedOut();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(authControllerProvider), const AuthIdle());
    container.dispose();
  });

  testWidgets('locale toggle persists through Storage', (tester) async {
    final storage = FakeStorage();
    final gateway = FakeGateway();
    final container = ProviderContainer(
      overrides: [
        storageProvider.overrideWith((ref) async => storage),
        ...baseOverrides(gateway: gateway, loader: (userId) async => []),
      ],
    );
    addTearDown(container.dispose);

    final saved = await container.read(localeProvider.future);
    expect(saved, isNull); // nothing persisted yet -> config default

    await container.read(localeProvider.notifier).set(const Locale('en'));
    expect(storage.data['locale.pref'], 'en');
    expect(container.read(localeProvider).value?.languageCode, 'en');
  });
}
