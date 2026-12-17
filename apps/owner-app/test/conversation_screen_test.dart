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
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/conversation_screen.dart';

import 'fakes.dart';

Conversation conv({
  bool open = true,
  String? contact = '+62 811',
  String? name = 'Siti',
  String id = 'conv-1',
  String visitorId = 'visitor-1',
}) => Conversation(
  id: id,
  businessId: 'biz-1',
  visitorId: visitorId,
  status: open ? 'open' : 'closed',
  visitorName: name,
  visitorContact: contact,
  unreadOwner: true,
  unanswered: true,
);

ChatMessage msg({
  String id = 'm-1',
  String sender = 'visitor',
  String body = 'Buka sampai jam berapa?',
  bool delivered = false,
  String? createdAt = '2026-09-27T09:14:00Z',
}) => ChatMessage(
  id: id,
  conversationId: 'conv-1',
  sender: sender,
  body: body,
  createdAt: createdAt == null ? null : DateTime.parse(createdAt).toUtc(),
);

/// Expected clock label under the machine's timezone (times render local).
String expectedTime(String isoUtc) => DateFormat.Hm('en').format(DateTime.parse(isoUtc).toLocal());

Future<FakeChatRepository> pumpThread(
  WidgetTester tester, {
  required FakeChatRepository repo,
  bool open = true,
}) async {
  // Tall enough for the thread + composer + quick-reply row.
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(repo),
        authUidProvider.overrideWithValue('user-1'),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ConversationScreen(
          businessId: 'biz-1',
          conversation: conv(open: open),
        ),
      ),
    ),
  );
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
        createdAt: '2026-09-27T09:14:10Z',
      ),
      msg(
        id: 'm-t',
        sender: 'team',
        body: 'Buka sampai 21:00 kak',
        createdAt: '2026-09-27T09:15:00Z',
      ),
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

  testWidgets('opening the thread marks visitor messages delivered + read', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);
    expect(repo.delivered, ['conv-1']);
    expect(repo.readMarked, ['conv-1']);
  });

  testWidgets('visitor message arriving while open re-marks receipts', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);
    expect(repo.delivered, hasLength(1));

    repo.emitChange(
      const MessageEvent(conversationId: 'conv-1', messageId: 'm-2', sender: 'visitor'),
    );
    await tester.pumpAndSettle();
    expect(repo.delivered, hasLength(2));
    expect(repo.readMarked, hasLength(2));

    // Messages from other conversations do not touch this thread.
    repo.emitChange(
      const MessageEvent(conversationId: 'conv-OTHER', messageId: 'm-3', sender: 'visitor'),
    );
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
    final composer = tester.widget<TextField>(find.byKey(const Key('composer')));
    expect(composer.controller!.text, isEmpty);
  });

  testWidgets('quick reply chips fill the composer for editing', (tester) async {
    final repo = FakeChatRepository(
      replies: [
        const QuickReply(id: 'qr-1', label: 'Jam buka', body: 'Kami buka 08:00-21:00', sort: 0),
      ],
    );
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);

    await tester.tap(find.byKey(const Key('quick-reply-qr-1')));
    await tester.pump();
    final composer = tester.widget<TextField>(find.byKey(const Key('composer')));
    expect(composer.controller!.text, 'Kami buka 08:00-21:00');
    // Filling is not sending.
    expect(repo.sent, isEmpty);
  });

  testWidgets('resolve closes the thread UI and disables the composer', (tester) async {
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

  testWidgets('resolved conversations load closed without a composer', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo, open: false);
    expect(find.text('This conversation is resolved.'), findsOneWidget);
    expect(find.byKey(const Key('composer')), findsNothing);
    // No receipts for a closed thread.
    expect(repo.delivered, isEmpty);
  });

  testWidgets('Counterline header, frosted composer and ivory/pine bubbles', (tester) async {
    final repo = FakeChatRepository(
      replies: const [QuickReply(id: 'qr-1', label: 'Jam buka', body: 'Buka 08.00-21.00', sort: 0)],
    );
    repo.messagesByConversation['conv-1'] = [
      msg(
        id: 'm-v',
        sender: 'visitor',
        body: 'Buka sampai jam berapa?',
        createdAt: '2026-09-27T09:14:00Z',
      ),
      msg(id: 'm-t', sender: 'team', body: 'Sampai 21.00 kak', createdAt: '2026-09-27T09:15:00Z'),
    ];
    await pumpThread(tester, repo: repo);

    expect(find.byKey(const Key('conversation-header')), findsOneWidget);
    expect(find.byKey(const Key('header-verification-badge')), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
    expect(find.byKey(const Key('composer-bar')), findsOneWidget);
    expect(find.byKey(const Key('send-location')), findsOneWidget);
    expect(find.byKey(const Key('composer-attach')), findsOneWidget);
    expect(find.byKey(const Key('quick-answers-trigger')), findsOneWidget);

    final visitorBubble = tester.widget<Container>(find.byKey(const Key('msg-m-v')));
    final visitorDecoration = visitorBubble.decoration! as BoxDecoration;
    expect(visitorDecoration.color, const Color(0xFFFFFDF9));
    expect(visitorDecoration.borderRadius, BorderRadius.circular(AppRadii.bubble));

    final staffBubble = tester.widget<Container>(find.byKey(const Key('msg-m-t')));
    final staffDecoration = staffBubble.decoration! as BoxDecoration;
    expect(staffDecoration.color, const Color(0xFF0E4D36));
    expect(staffDecoration.borderRadius, BorderRadius.circular(AppRadii.bubble));

    // Timestamps use Source Code Pro (tabular figures live on monoSm).
    final timestamp = tester.widget<Text>(find.text(expectedTime('2026-09-27T09:14:00Z')));
    expect(timestamp.style?.fontFamily, 'Source Code Pro');
    expect(timestamp.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
  });

  testWidgets('unverified visitor shows the unverified header badge', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(repo),
          authUidProvider.overrideWithValue('user-1'),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConversationScreen(businessId: 'biz-1', conversation: conv(contact: null)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('header-verification-badge')), findsOneWidget);
    expect(find.text('Unverified'), findsOneWidget);
  });

  testWidgets('Send Location, attachment sheet and quick-answer trigger work', (tester) async {
    final repo = FakeChatRepository();
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);

    await tester.tap(find.byKey(const Key('send-location')));
    await tester.pumpAndSettle();
    expect(repo.sent.single.body, 'Shared my location.');
    final composer = tester.widget<TextField>(find.byKey(const Key('composer')));
    expect(composer.controller!.text, isEmpty);

    await tester.tap(find.byKey(const Key('composer-attach')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('composer-sheet')), findsOneWidget);
    expect(find.text("Media attachments aren't available yet."), findsOneWidget);

    Navigator.of(tester.element(find.byKey(const Key('composer-sheet')))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick-answers-trigger')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('composer-sheet')), findsOneWidget);
    expect(find.text('No quick answers saved yet.'), findsOneWidget);
  });

  testWidgets('send failure keeps the draft and retry resends it', (tester) async {
    final repo = FakeChatRepository(sendError: Exception('offline'));
    repo.messagesByConversation['conv-1'] = [msg()];
    await pumpThread(tester, repo: repo);

    await tester.enterText(find.byKey(const Key('composer')), 'Halo kak');
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();

    expect(repo.sent, isEmpty);
    expect(find.byKey(const Key('send-error')), findsOneWidget);
    expect(find.text('Failed to send. Try again.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(const Key('composer'))).controller!.text,
      'Halo kak',
    );

    repo.sendError = null;
    await tester.tap(find.byKey(const Key('send-retry')));
    await tester.pumpAndSettle();

    expect(repo.sent.single.body, 'Halo kak');
    expect(find.byKey(const Key('send-error')), findsNothing);
    expect(tester.widget<TextField>(find.byKey(const Key('composer'))).controller!.text, isEmpty);
  });

  testWidgets('no active chat shows the empty state without a composer', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
          authUidProvider.overrideWithValue('user-1'),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConversationScreen(businessId: 'biz-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('no-active-chat')), findsOneWidget);
    expect(find.text('No active chat'), findsOneWidget);
    expect(find.byKey(const Key('composer')), findsNothing);
    expect(find.byKey(const Key('thread-list')), findsNothing);
  });

  testWidgets('desktop renders queue, chat and visitor context panes', (tester) async {
    final repo = FakeChatRepository(
      existing: [
        conv(id: 'conv-1', name: 'Siti'),
        Conversation(
          id: 'conv-2',
          businessId: 'biz-1',
          visitorId: 'visitor-2',
          status: 'open',
          visitorName: 'Budi',
          visitorContact: '+62 822',
          lastMessageAt: DateTime.utc(2026, 9, 27, 9, 20),
        ),
      ],
    );
    repo.messagesByConversation['conv-1'] = [msg()];
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(repo),
          authUidProvider.overrideWithValue('user-1'),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConversationScreen(businessId: 'biz-1', conversation: conv()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('conversation-queue-pane')), findsOneWidget);
    expect(find.byKey(const Key('conversation-center-pane')), findsOneWidget);
    expect(find.byKey(const Key('visitor-context-panel')), findsOneWidget);
    expect(find.byKey(const Key('shared-location-section')), findsOneWidget);
    expect(find.byKey(const Key('shared-media-section')), findsOneWidget);
    expect(find.text('Shared Location'), findsOneWidget);
    expect(find.text('Shared Media'), findsOneWidget);
    expect(find.byKey(const Key('queue-row-conv-2')), findsOneWidget);

    // Picking another item in the queue replaces the center conversation.
    await tester.tap(find.byKey(const Key('queue-conversation-conv-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('conversation-screen')), findsOneWidget);
    expect(find.text('Budi'), findsWidgets);
  });

  testWidgets('desktop with no active chat keeps queue and context panes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(FakeChatRepository(existing: [conv()])),
          authUidProvider.overrideWithValue('user-1'),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConversationScreen(businessId: 'biz-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('conversation-queue-pane')), findsOneWidget);
    expect(find.byKey(const Key('no-active-chat')), findsOneWidget);
    expect(find.byKey(const Key('visitor-context-empty')), findsOneWidget);
    expect(find.byKey(const Key('queue-row-conv-1')), findsOneWidget);
  });
}
