// Inbox widget tests (TASK-MOB-007 AC1): activity-sorted list, unread
// badge, unanswered marker, tile -> thread navigation, live typing dots,
// and refetch on realtime deltas — all through the FakeChatRepository.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/inbox_screen.dart';

import 'fakes.dart';

Conversation conv({
  String id = 'conv-1',
  String? name = 'Siti',
  String? contact = '+62 811',
  String? lastAt = '2026-09-27T09:15:00Z',
  bool unread = false,
  bool unanswered = false,
}) =>
    Conversation(
      id: id,
      businessId: 'biz-1',
      visitorId: 'visitor-$id',
      status: 'open',
      visitorName: name,
      visitorContact: contact,
      unreadOwner: unread,
      unanswered: unanswered,
      lastMessageAt:
          lastAt == null ? null : DateTime.parse(lastAt).toUtc(),
    );

Future<FakeChatRepository> pumpInbox(WidgetTester tester,
    {required FakeChatRepository repo}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      chatRepositoryProvider.overrideWithValue(repo),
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
  return repo;
}

void main() {
  testWidgets('list is sorted by last activity with unread + unanswered',
      (tester) async {
    // conv-old is more recent but quiet; conv-2 is unread + unanswered.
    final repo = FakeChatRepository(existing: [
      conv(id: 'conv-1', lastAt: '2026-09-27T08:00:00Z'),
      conv(
          id: 'conv-2',
          name: 'Budi',
          lastAt: '2026-09-27T09:15:00Z',
          unread: true,
          unanswered: true),
    ]);
    await pumpInbox(tester, repo: repo);

    expect(find.byKey(const Key('inbox-unread-0')), findsOneWidget);
    expect(find.byKey(const Key('inbox-unanswered-0')), findsOneWidget);
    expect(find.byKey(const Key('inbox-unread-1')), findsNothing);
    // Names and fallback both render.
    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Siti'), findsOneWidget);
  });

  testWidgets('empty inbox shows its placeholder', (tester) async {
    await pumpInbox(tester, repo: FakeChatRepository());
    expect(find.text('No conversations yet.'), findsOneWidget);
  });

  testWidgets('realtime delta refetches: badge appears on the updated tile',
      (tester) async {
    final repo = FakeChatRepository(
        existing: [conv(id: 'conv-1', unread: false, unanswered: false)]);
    await pumpInbox(tester, repo: repo);
    expect(find.byKey(const Key('inbox-unread-0')), findsNothing);

    // The same conversation flips unread server-side; conversation.updated
    // (postgres update) triggers the refetch.
    repo.existing[0] = conv(id: 'conv-1', unread: true, unanswered: true);
    repo.emitChange(const ConversationEvent(conversationId: 'conv-1'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('inbox-unread-0')), findsOneWidget);
    expect(find.byKey(const Key('inbox-unanswered-0')), findsOneWidget);
  });

  testWidgets('tapping a tile opens the thread for that conversation',
      (tester) async {
    final repo =
        FakeChatRepository(existing: [conv(id: 'conv-1')]);
    await pumpInbox(tester, repo: repo);
    await tester.tap(find.byKey(const Key('inbox-tile-0')));
    await tester.pumpAndSettle();

    expect(find.byType(InboxScreen), findsNothing);
    // Thread chrome: visitor name in the app bar, empty-thread placeholder.
    expect(find.text('Siti'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('typing presence renders on the matching tile',
      (tester) async {
    final repo = FakeChatRepository(existing: [
      conv(id: 'conv-1'),
      conv(id: 'conv-2', name: 'Budi'),
    ]);
    await pumpInbox(tester, repo: repo);
    expect(find.byKey(const Key('inbox-typing-0')), findsNothing);

    repo.emitTyping({'visitor-conv-1'});
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inbox-typing-0')), findsOneWidget);
    expect(find.byKey(const Key('inbox-typing-1')), findsNothing);
  });
}
