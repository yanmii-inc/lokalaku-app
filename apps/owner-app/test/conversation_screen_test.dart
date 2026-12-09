// Thread widget tests (TASK-MOB-007 AC2–AC4): rendering with timestamps
// and sent markers, auto-reply styling, receipt marking on open and on
// live visitor messages, send payload, quick replies, resolve / block /
// report actions.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/conversation_screen.dart';

import 'fakes.dart';

Conversation conv({bool open = true}) => Conversation(
      id: 'conv-1',
      businessId: 'biz-1',
      visitorId: 'visitor-1',
      status: open ? 'open' : 'closed',
      visitorName: 'Siti',
      visitorContact: '+62 811',
      unreadOwner: true,
      unanswered: true,
    );

ChatMessage msg({
  String id = 'm-1',
  String sender = 'visitor',
  String body = 'Buka sampai jam berapa?',
  bool delivered = false,
  String? createdAt = '2026-09-27T09:14:00Z',
}) =>
    ChatMessage(
      id: id,
      conversationId: 'conv-1',
      sender: sender,
      body: body,
      createdAt: createdAt == null ? null : DateTime.parse(createdAt).toUtc(),
    );

/// Expected clock label under the machine's timezone (times render local).
String expectedTime(String isoUtc) =>
    DateFormat.Hm('en').format(DateTime.parse(isoUtc).toLocal());

Future<FakeChatRepository> pumpThread(
  WidgetTester tester, {
  required FakeChatRepository repo,
  bool open = true,
}) async {
  // Tall enough for the thread + composer + quick-reply row.
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      chatRepositoryProvider.overrideWithValue(repo),
      authUidProvider.overrideWithValue('user-1'),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ConversationScreen(
          businessId: 'biz-1', conversation: conv(open: open)),
    ),
  ));
  // Pumps: initial build + the post-frame receipt marking microtasks.
  await tester.pumpAndSettle();
  await tester.pump();
  return repo;
}

void main() {
  testWidgets('renders messages with timestamps, sent markers, '
      'distinct auto-replies, visitor identity in the header', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [
      msg(id: 'm-v', sender: 'visitor'),
      msg(
          id: 'm-s',
          sender: 'system',
          body: 'Halo, kami balas segera.',
          createdAt: '2026-09-27T09:14:10Z'),
      msg(
          id: 'm-t',
          sender: 'team',
          body: 'Buka sampai 21:00 kak',
          createdAt: '2026-09-27T09:15:00Z'),
    ];
    await pumpThread(tester, repo: repo);

    expect(find.text('Siti'), findsOneWidget);
    expect(find.text('+62 811'), findsOneWidget);
    expect(find.text('Buka sampai jam berapa?'), findsOneWidget);
    expect(find.text('Buka sampai 21:00 kak'), findsOneWidget);
    expect(find.text('Halo, kami balas segera.'), findsOneWidget);
    expect(find.text('Auto-reply'), findsOneWidget);
    // Timestamps render (localized clock, asserted timezone-agnostically).
    expect(find.text(expectedTime('2026-09-27T09:15:00Z')), findsOneWidget);
    // Team bubble with no delivery receipt shows the single-check sent
    // mark; visitor/system bubbles carry none.
    expect(find.byIcon(Icons.done), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsNothing);
  });

  testWidgets('opening the thread marks visitor messages delivered + read',
      (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);
    expect(repo.delivered, ['conv-1']);
    expect(repo.readMarked, ['conv-1']);
  });

  testWidgets('visitor message arriving while open re-marks receipts',
      (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);
    expect(repo.delivered, hasLength(1));

    repo.emitChange(const MessageEvent(
        conversationId: 'conv-1', messageId: 'm-2', sender: 'visitor'));
    await tester.pumpAndSettle();
    expect(repo.delivered, hasLength(2));
    expect(repo.readMarked, hasLength(2));

    // Messages from other conversations do not touch this thread.
    repo.emitChange(const MessageEvent(
        conversationId: 'conv-OTHER', messageId: 'm-3', sender: 'visitor'));
    await tester.pumpAndSettle();
    expect(repo.delivered, hasLength(2));
  });

  testWidgets('send goes to the repository with sender pinned and clears '
      'the composer', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);

    await tester.enterText(find.byKey(const Key('composer')), '  Halo kak  ');
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();

    final sent = repo.sent.single;
    expect(sent.conversationId, 'conv-1');
    expect(sent.businessId, 'biz-1');
    expect(sent.senderUserId, 'user-1');
    expect(sent.body, 'Halo kak'); // trimmed client-side (2000-cap contract)
    final composer =
        tester.widget<TextField>(find.byKey(const Key('composer')));
    expect(composer.controller!.text, isEmpty);
  });

  testWidgets('quick reply chips fill the composer for editing',
      (tester) async {
    final repo = FakeChatRepository(replies: [
      const QuickReply(
          id: 'qr-1', label: 'Jam buka', body: 'Kami buka 08:00-21:00', sort: 0),
    ]);
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);

    await tester.tap(find.byKey(const Key('quick-reply-qr-1')));
    await tester.pump();
    final composer =
        tester.widget<TextField>(find.byKey(const Key('composer')));
    expect(composer.controller!.text, 'Kami buka 08:00-21:00');
    // Filling is not sending.
    expect(repo.sent, isEmpty);
  });

  testWidgets('resolve closes the thread UI and disables the composer',
      (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);

    await tester.tap(find.byKey(const Key('thread-actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-resolve')));
    await tester.pumpAndSettle();

    expect(repo.resolved, ['conv-1']);
    expect(find.text('This conversation is resolved.'), findsOneWidget);
    expect(find.byKey(const Key('composer')), findsNothing);
  });

  testWidgets('block + report spam reach the repository', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);

    await tester.tap(find.byKey(const Key('thread-actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-block')));
    await tester.pumpAndSettle();
    expect(repo.blocked, ['visitor-1']);

    await tester.tap(find.byKey(const Key('thread-actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('action-report')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('report-note')), 'spam bot');
    await tester.tap(find.byKey(const Key('report-submit')));
    await tester.pumpAndSettle();
    expect(repo.reported.single.note, 'spam bot');
    expect(repo.reported.single.businessId, 'biz-1');
  });

  testWidgets('resolved conversations load closed without a composer',
      (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo, open: false);
    expect(find.text('This conversation is resolved.'), findsOneWidget);
    expect(find.byKey(const Key('composer')), findsNothing);
    // No receipts for a closed thread.
    expect(repo.delivered, isEmpty);
  });
}
