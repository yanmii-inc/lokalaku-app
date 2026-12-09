// Shared-inbox UX tests (TASK-MOB-012): soft-claim presence hint (AC1),
// sender display names on team messages (AC2), handled-by badge on tiles
// (AC4) — all through the FakeChatRepository + FakeTeamRepository.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/data/team_models.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/conversation_screen.dart';
import 'package:lokalaku/screens/inbox_screen.dart';

import 'fakes.dart';

TeamMember _member(String id, String name) => TeamMember(
      userId: id,
      displayName: name,
      role: 'staff',
      onDuty: false,
      joinedAt: DateTime.utc(2026, 9, 1),
    );

Conversation _conv(
  String id, {
  String? handledBy,
  bool unread = false,
  bool unanswered = false,
}) =>
    Conversation(
      id: id,
      businessId: 'biz-1',
      visitorId: 'visitor-$id',
      status: 'open',
      visitorName: 'Siti',
      visitorContact: '+62 811',
      unreadOwner: unread,
      unanswered: unanswered,
      handledByUserId: handledBy,
      lastMessageAt: DateTime.utc(2026, 9, 27, 9, 15),
    );

ChatMessage _msg(String id, String sender, {String? from}) => ChatMessage(
      id: id,
      conversationId: 'conv-1',
      sender: sender,
      body: 'halo',
      senderUserId: from,
      createdAt: DateTime.utc(2026, 9, 27, 9, 10),
    );

Future<void> pumpThread(
  WidgetTester tester,
  FakeChatRepository repo, {
  required FakeTeamRepository team,
}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      chatRepositoryProvider.overrideWithValue(repo),
      teamRepositoryProvider.overrideWithValue(team),
      authUidProvider.overrideWithValue('user-1'),
    ],
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ConversationScreen(
        businessId: 'biz-1',
        conversation: _stubConv,
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

const _stubConv = Conversation(
  id: 'conv-1',
  businessId: 'biz-1',
  visitorId: 'visitor-conv-1',
  status: 'open',
  visitorName: 'Siti',
);

Future<void> pumpInbox(
  WidgetTester tester,
  FakeChatRepository repo, {
  required FakeTeamRepository team,
}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      chatRepositoryProvider.overrideWithValue(repo),
      teamRepositoryProvider.overrideWithValue(team),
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

// A fresh thread fixture: one visitor message in conv-1, both members known.
Future<FakeChatRepository> _threadFixture(
  WidgetTester tester, {
  List<ChatMessage> messages = const [],
}) async {
  final repo = FakeChatRepository(existing: [_conv('conv-1')]);
  repo.messagesByConversation['conv-1'] = messages.isEmpty
      ? [_msg('m1', 'visitor')]
      : messages;
  await pumpThread(
    tester,
    repo,
    team: FakeTeamRepository(existingMembers: [
      _member('user-1', 'Andi'),
      _member('user-2', 'Budi'),
    ]),
  );
  return repo;
}

void main() {
  group('soft-claim hint (TASK-MOB-012 AC1)', () {
    testWidgets('shows who is viewing the thread', (tester) async {
      final repo = await _threadFixture(tester);
      expect(find.byKey(const Key('claim-hint')), findsNothing);

      // user-2 opens the same thread on their phone.
      repo.emitViewers({
        'conv-1': {'user-2'},
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('claim-hint')), findsOneWidget);
      expect(find.text('Budi is replying'), findsOneWidget);
    });

    testWidgets('hidden when nobody else is viewing', (tester) async {
      final repo = await _threadFixture(tester);

      // Presence fires but names only another conversation.
      repo.emitViewers({
        'conv-other': {'user-2'},
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('claim-hint')), findsNothing);
      expect(find.text('Budi is replying'), findsNothing);
    });

    testWidgets('my own presence never triggers the hint (self exclusion)',
        (tester) async {
      final repo = await _threadFixture(tester);

      // The thread tracked user-1 (me); the presence map holds only me.
      repo.emitViewers({
        'conv-1': {'user-1'},
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('claim-hint')), findsNothing);
    });

    testWidgets('opening the thread publishes the soft claim', (tester) async {
      final repo = FakeChatRepository(existing: [_conv('conv-1')]);
      repo.messagesByConversation['conv-1'] = [_msg('m1', 'visitor')];
      final team = FakeTeamRepository(existingMembers: [
        _member('user-1', 'Andi'),
        _member('user-2', 'Budi'),
      ]);
      await pumpThread(tester, repo, team: team);

      expect(repo.trackedViews, hasLength(1));
      expect(repo.trackedViews.single.conversationId, 'conv-1');
      expect(repo.trackedViews.single.userId, 'user-1');

      // Closing the thread leaves the presence again.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(repo.untrackCalls, 1);
    });

    testWidgets('hint never blocks the composer', (tester) async {
      final repo = await _threadFixture(tester);
      repo.emitViewers({
        'conv-1': {'user-2'},
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('claim-hint')), findsOneWidget);

      // The composer is enabled and a send still goes through.
      final composer =
          tester.widget<TextField>(find.byKey(const Key('composer')));
      expect(composer.enabled, isNot(false));
      await tester.enterText(find.byKey(const Key('composer')), 'tunggu ya');
      await tester.tap(find.byKey(const Key('send')));
      await tester.pumpAndSettle();

      expect(repo.sent, hasLength(1));
      expect(repo.sent.single.body, 'tunggu ya');
      // The hint stays advisory: it shows, the message went out anyway.
      expect(find.byKey(const Key('claim-hint')), findsOneWidget);
    });
  });

  group('sender names on team messages (TASK-MOB-012 AC2)', () {
    testWidgets('team bubbles show the member display name', (tester) async {
      await _threadFixture(tester, messages: [
        _msg('m1', 'visitor'),
        _msg('m2', 'team', from: 'user-2'),
        _msg('m3', 'system'),
      ]);

      // Budi's bubble carries his name; visitor/system bubbles do not.
      expect(find.byKey(const Key('msg-sender-m2')), findsOneWidget);
      expect(find.text('Budi'), findsOneWidget);
      expect(find.byKey(const Key('msg-sender-m1')), findsNothing);
      expect(find.byKey(const Key('msg-sender-m3')), findsNothing);
    });

    testWidgets('my own team messages carry no sender label', (tester) async {
      await _threadFixture(tester, messages: [
        _msg('m1', 'visitor'),
        _msg('m2', 'team', from: 'user-1'),
      ]);

      expect(find.byKey(const Key('msg-sender-m2')), findsNothing);
      expect(find.byKey(const Key('msg-sender-m1')), findsNothing);
    });
  });

  group('handled badge (TASK-MOB-012 AC4)', () {
    testWidgets('tile shows Ditangani oleh {nama} while handled',
        (tester) async {
      final repo = FakeChatRepository(existing: [
        _conv('conv-1', handledBy: 'user-2'),
      ]);
      await pumpInbox(
        tester,
        repo,
        team: FakeTeamRepository(existingMembers: [
          _member('user-1', 'Andi'),
          _member('user-2', 'Budi'),
        ]),
      );

      expect(find.byKey(const Key('inbox-handled-0')), findsOneWidget);
      expect(find.text('Handled by Budi'), findsOneWidget);
    });

    testWidgets('refetch clears the badge when the server resets the column',
        (tester) async {
      final repo = FakeChatRepository(existing: [
        _conv('conv-1', handledBy: 'user-2'),
      ]);
      final team = FakeTeamRepository(existingMembers: [
        _member('user-1', 'Andi'),
        _member('user-2', 'Budi'),
      ]);
      await pumpInbox(tester, repo, team: team);
      expect(find.byKey(const Key('inbox-handled-0')), findsOneWidget);

      // The server reset handled_by_user_id (AC4: cleared on refetch); a
      // conversation delta triggers the inbox refetch.
      repo.existing[0] = _conv('conv-1');
      repo.emitChange(const ConversationEvent(conversationId: 'conv-1'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('inbox-handled-0')), findsNothing);
    });

    testWidgets('unhandled tiles keep the contact line', (tester) async {
      await pumpInbox(
        tester,
        FakeChatRepository(existing: [
          _conv('conv-1'),
        ]),
        team: FakeTeamRepository(existingMembers: []),
      );

      expect(find.byKey(const Key('inbox-handled-0')), findsNothing);
      expect(find.text('+62 811'), findsOneWidget);
    });

    testWidgets('thread app bar shows the live handled line', (tester) async {
      final repo = FakeChatRepository(existing: [
        _conv('conv-1', handledBy: 'user-2'),
      ]);
      repo.messagesByConversation['conv-1'] = [_msg('m1', 'visitor')];
      await pumpThread(
        tester,
        repo,
        team: FakeTeamRepository(existingMembers: [
          _member('user-1', 'Andi'),
          _member('user-2', 'Budi'),
        ]),
      );

      expect(find.byKey(const Key('handled-line')), findsOneWidget);
      expect(find.text('Handled by Budi'), findsOneWidget);
    });
  });
}
