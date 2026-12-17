// Counterline Waiting Line widget tests (TASK-MOB-047): warm tonal queue and
// callback cards with 10px radii, verification badges, Source Code Pro wait
// times, the terracotta priority/incoming banner with verb-first Accept Call
// and Pick First actions, item navigation, and empty/error states.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/inbox_screen.dart';
import 'package:lokalaku/services/callback_launcher.dart';

import 'fakes.dart';

Conversation _conv({
  required String id,
  required String name,
  String? contact = '+62 811',
  required DateTime lastMessageAt,
}) => Conversation(
  id: id,
  businessId: 'biz-1',
  visitorId: 'visitor-$id',
  status: 'open',
  visitorName: name,
  visitorContact: contact,
  unreadOwner: true,
  unanswered: true,
  lastMessageAt: lastMessageAt,
);

Callback _callback({
  required String id,
  required String name,
  String status = 'new',
  String phone = '+62 811 234 5678',
  DateTime? createdAt,
}) => Callback(
  id: id,
  businessId: 'biz-1',
  name: name,
  phone: phone,
  status: status,
  createdAt: createdAt ?? DateTime.now().toUtc().subtract(const Duration(minutes: 2)),
);

Future<void> _pumpInbox(
  WidgetTester tester, {
  required FakeChatRepository chat,
  required FakeCallbackRepository callbacks,
  Size size = const Size(800, 1600),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.binding.setSurfaceSize(size);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(chat),
        callbackRepositoryProvider.overrideWithValue(callbacks),
        callbackLauncherProvider.overrideWithValue(FakeCallbackLauncher()),
        authUidProvider.overrideWithValue('user-1'),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: InboxScreen(businessId: 'biz-1'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('queue and callback cards use tonal 10px cards, badges and mono waits', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    final chat = FakeChatRepository(
      existing: [
        _conv(id: 'conv-1', name: 'Siti', lastMessageAt: now.subtract(const Duration(minutes: 4))),
        _conv(
          id: 'conv-2',
          name: 'Budi',
          contact: null,
          lastMessageAt: now.subtract(const Duration(minutes: 9)),
        ),
      ],
    );
    final callbacks = FakeCallbackRepository(
      existing: [
        _callback(id: 'cb-1', name: 'Rina', createdAt: now.subtract(const Duration(minutes: 2))),
        _callback(
          id: 'cb-2',
          name: 'Dedi',
          status: 'handled',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ],
    );

    await _pumpInbox(tester, chat: chat, callbacks: callbacks);

    // Queue rows: verified/unverified badges + wait-time keys.
    final tile = tester.widget<Material>(find.byKey(const Key('inbox-tile-0')));
    expect(tile.color, const Color(0xFFFFFDF9));
    expect(tile.borderRadius, BorderRadius.circular(AppRadii.card));
    expect(AppRadii.card, 10.0);
    expect(
      find.descendant(of: find.byKey(const Key('inbox-tile-0')), matching: find.text('Verified')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key('inbox-tile-1')), matching: find.text('Unverified')),
      findsOneWidget,
    );

    final wait = tester.widget<Text>(find.byKey(const Key('inbox-wait-0')));
    expect(wait.data, matches(RegExp(r'^\d+m wait$')));
    expect(wait.style?.fontFamily, 'Source Code Pro');

    // Callback cards share the same tonal language and tabular wait label.
    final callbackCard = find.byKey(const Key('callback-tile-cb-1'));
    expect(callbackCard, findsOneWidget);
    final callbackWait = tester.widget<Text>(find.byKey(const Key('callback-wait-cb-1')));
    expect(callbackWait.data, matches(RegExp(r'^\d+m wait$')));
    expect(callbackWait.style?.fontFamily, 'Source Code Pro');
    final callbackMaterial = tester.widget<Material>(
      find.descendant(of: callbackCard, matching: find.byType(Material)).first,
    );
    expect(callbackMaterial.borderRadius, BorderRadius.circular(AppRadii.card));
  });

  testWidgets('incoming callback banner offers Accept Call and Pick First', (tester) async {
    final chat = FakeChatRepository(
      existing: [_conv(id: 'conv-1', name: 'Siti', lastMessageAt: DateTime.now().toUtc())],
    );
    final callbacks = FakeCallbackRepository(
      existing: [_callback(id: 'cb-1', name: 'Rina')],
    );
    await _pumpInbox(tester, chat: chat, callbacks: callbacks);

    expect(find.byKey(const Key('waiting-priority-banner')), findsOneWidget);
    expect(find.text('Incoming callback · Rina'), findsOneWidget);
    expect(find.byKey(const Key('priority-wait-label')), findsOneWidget);
    expect(find.text('Accept Call'), findsOneWidget);
    expect(find.text('Pick First'), findsOneWidget);

    final bannerWait = tester.widget<Text>(find.byKey(const Key('priority-wait-label')));
    expect(bannerWait.style?.fontFamily, 'Source Code Pro');

    // Accept Call opens callback triage for the incoming request.
    await tester.tap(find.byKey(const Key('priority-accept-call')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('callback-detail')), findsOneWidget);
  });

  testWidgets('Pick First opens the newest waiting conversation', (tester) async {
    final now = DateTime.now().toUtc();
    final chat = FakeChatRepository(
      existing: [
        _conv(
          id: 'conv-old',
          name: 'Siti',
          lastMessageAt: now.subtract(const Duration(minutes: 20)),
        ),
        _conv(
          id: 'conv-new',
          name: 'Budi',
          lastMessageAt: now.subtract(const Duration(minutes: 1)),
        ),
      ],
    );
    await _pumpInbox(tester, chat: chat, callbacks: FakeCallbackRepository());

    expect(find.byKey(const Key('waiting-priority-banner')), findsOneWidget);
    expect(find.text('2 visitors waiting'), findsOneWidget);
    await tester.tap(find.byKey(const Key('priority-pick-first')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('conversation-screen')), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);
  });

  testWidgets('tapping a waiting callback opens the callback detail flow', (tester) async {
    await _pumpInbox(
      tester,
      chat: FakeChatRepository(),
      callbacks: FakeCallbackRepository(
        existing: [_callback(id: 'cb-1', name: 'Rina')],
      ),
    );

    await tester.tap(find.byKey(const Key('callback-tile-cb-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('callback-detail')), findsOneWidget);
    expect(find.text('Rina'), findsOneWidget);
  });

  testWidgets('empty queue shows the empty states for chats and callbacks', (tester) async {
    await _pumpInbox(tester, chat: FakeChatRepository(), callbacks: FakeCallbackRepository());

    expect(find.byKey(const Key('inbox-empty')), findsOneWidget);
    expect(find.text('No conversations yet.'), findsOneWidget);
    expect(find.byKey(const Key('waiting-priority-banner')), findsNothing);
    expect(find.text('0'), findsWidgets);

    await tester.tap(find.byKey(const Key('inbox-filter-callback')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('callbacks-empty')), findsOneWidget);
    expect(find.text('No callback requests.'), findsOneWidget);
  });

  testWidgets('queue load error shows a retryable error state', (tester) async {
    await _pumpInbox(
      tester,
      chat: FakeChatRepository(loadError: Exception('offline')),
      callbacks: FakeCallbackRepository(),
    );

    expect(find.byKey(const Key('inbox-error-state')), findsOneWidget);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.byKey(const Key('inbox-retry')), findsOneWidget);
  });
}
