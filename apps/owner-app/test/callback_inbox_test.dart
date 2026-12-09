// Callback inbox widget tests (TASK-MOB-013 AC1/AC3): the distinct
// callback section renders name/phone/timestamp with Call back / WhatsApp /
// Mark done, mark-done flips the tile for everyone after the refetch, and a
// callback push (realert) refetches the list.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/inbox_screen.dart';
import 'package:lokalaku/services/callback_launcher.dart';
import 'package:lokalaku/services/push_router.dart';

import 'fakes.dart';

Callback callbackFixture({
  String id = 'cb-1',
  String status = 'new',
  String name = 'Siti',
  String phone = '+62 811 234 5678',
}) =>
    Callback(
      id: id,
      businessId: 'biz-1',
      name: name,
      phone: phone,
      status: status,
      createdAt: DateTime.utc(2026, 10, 1, 8, 15),
    );

Future<void> pumpInboxWithCallbacks(
  WidgetTester tester, {
  required FakeCallbackRepository repo,
  required FakeCallbackLauncher launcher,
}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
      callbackRepositoryProvider.overrideWithValue(repo),
      callbackLauncherProvider.overrideWithValue(launcher),
      authUidProvider.overrideWithValue('user-1'),
    ],
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: InboxScreen(businessId: 'biz-1'),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('callback section renders name, phone and timestamp',
      (tester) async {
    await pumpInboxWithCallbacks(
      tester,
      repo: FakeCallbackRepository(existing: [callbackFixture()]),
      launcher: FakeCallbackLauncher(),
    );
    expect(find.text('Callback requests'), findsOneWidget);
    expect(find.text('Siti'), findsOneWidget);
    expect(find.textContaining('+62 811 234 5678'), findsOneWidget);
    // Rendered in the host's local zone, 'en' locale — compute, don't hardcode.
    final localTime =
        DateFormat.Hm('en').format(DateTime.utc(2026, 10, 1, 8, 15).toLocal());
    expect(find.textContaining(localTime), findsOneWidget);
    expect(find.byKey(const Key('callback-call-cb-1')), findsOneWidget);
    expect(find.byKey(const Key('callback-whatsapp-cb-1')), findsOneWidget);
    expect(find.byKey(const Key('callback-done-cb-1')), findsOneWidget);
  });

  testWidgets('Call back opens the dialer with the stored number',
      (tester) async {
    final launcher = FakeCallbackLauncher();
    await pumpInboxWithCallbacks(
      tester,
      repo: FakeCallbackRepository(existing: [callbackFixture()]),
      launcher: launcher,
    );
    await tester.tap(find.byKey(const Key('callback-call-cb-1')));
    await tester.pumpAndSettle();
    expect(launcher.dialed, ['+62 811 234 5678']);
  });

  testWidgets('WhatsApp opens wa.me prefill: stored text beats the default',
      (tester) async {
    final launcher = FakeCallbackLauncher();
    await pumpInboxWithCallbacks(
      tester,
      repo: FakeCallbackRepository(
        existing: [callbackFixture()],
        settings: const ContactSettings(
          whatsappPrefill: 'Halo, ini Warung Budi.',
        ),
      ),
      launcher: launcher,
    );
    await tester.tap(find.byKey(const Key('callback-whatsapp-cb-1')));
    await tester.pumpAndSettle();
    expect(launcher.waOpened, hasLength(1));
    expect(launcher.waOpened.single.phone, '+62 811 234 5678');
    expect(launcher.waOpened.single.message, 'Halo, ini Warung Budi.');
  });

  testWidgets('WhatsApp falls back to the localized default prefill',
      (tester) async {
    final launcher = FakeCallbackLauncher();
    await pumpInboxWithCallbacks(
      tester,
      repo: FakeCallbackRepository(existing: [callbackFixture()]),
      launcher: launcher,
    );
    await tester.tap(find.byKey(const Key('callback-whatsapp-cb-1')));
    await tester.pumpAndSettle();
    expect(launcher.waOpened.single.message,
        'Hello, we are following up on the callback request you sent.');
  });

  testWidgets('Mark done records actor and flips the tile to handled',
      (tester) async {
    final repo = FakeCallbackRepository(existing: [callbackFixture()]);
    await pumpInboxWithCallbacks(
      tester,
      repo: repo,
      launcher: FakeCallbackLauncher(),
    );
    await tester.tap(find.byKey(const Key('callback-done-cb-1')));
    await tester.pumpAndSettle();

    expect(repo.markedDone.single.callbackId, 'cb-1');
    expect(repo.markedDone.single.userId, 'user-1');
    expect(find.text('Callback marked done'), findsOneWidget);
    // The refetch shows the handled state; the actions are gone.
    expect(find.byKey(const Key('callback-handled-cb-1')), findsOneWidget);
    expect(find.byKey(const Key('callback-done-cb-1')), findsNothing);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('a callback push (realert) refetches the list', (tester) async {
    final repo = FakeCallbackRepository(existing: [callbackFixture(id: 'cb-1')]);
    final bus = StreamController<AppPush>.broadcast();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
        callbackRepositoryProvider.overrideWithValue(repo),
        callbackLauncherProvider.overrideWithValue(FakeCallbackLauncher()),
        callbackPushBusProvider.overrideWithValue(bus),
        authUidProvider.overrideWithValue('user-1'),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InboxScreen(businessId: 'biz-1'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Siti'), findsOneWidget);

    // A new callback arrives server-side; the push tells the list to refetch.
    repo.existing = [
      callbackFixture(id: 'cb-2', name: 'Budi'),
      callbackFixture(id: 'cb-1'),
    ];
    bus.add(const CallbackPush(
      kind: CallbackPushKind.realert,
      callbackId: 'cb-2',
      businessId: 'biz-1',
    ));
    await tester.pumpAndSettle();
    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('no repository (error state) leaves the inbox functional',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
        authUidProvider.overrideWithValue('user-1'),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InboxScreen(businessId: 'biz-1'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('callbacks-section')), findsNothing);
    expect(find.text('No conversations yet.'), findsOneWidget);
  });
}
