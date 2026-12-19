// TASK-MOB-053 regression tests: the production Counterline shell renders real
// business profile data, never fixture defaults; missing data uses explicit
// fallbacks; location sharing requires a real address; verification copy is
// contact-on-file wording and callbacks are not hardcoded verified.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/data/feed_repository.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/profile_models.dart';
import 'package:lokalaku/data/profile_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/features/calls/on_call_screen.dart';
import 'package:lokalaku/features/calls/voice_call_controller.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/active_chat_view.dart';
import 'package:lokalaku/screens/feed_view.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';

import 'fakes.dart';

class _EnLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('en');
}

Conversation _conv(
  String id, {
  String? contact = '+62 811-000',
  String? name = 'Rina Sari',
  bool unanswered = true,
}) => Conversation(
  id: id,
  businessId: 'biz-1',
  visitorId: 'vis-$id',
  status: 'open',
  visitorName: name,
  visitorContact: contact,
  unreadOwner: true,
  unanswered: unanswered,
  lastMessageAt: DateTime.utc(2026, 12, 18, 10, 40),
  createdAt: DateTime.utc(2026, 12, 18, 10, 38),
);

Callback _callback({String phone = '+62 811 234 5678', String? note = 'Lens pickup'}) => Callback(
  id: 'cb-1',
  businessId: 'biz-1',
  name: 'Daniel Park',
  phone: phone,
  note: note,
  status: 'new',
  createdAt: DateTime.utc(2026, 12, 18, 10, 41),
);

Future<({ProviderContainer container, FakeChatRepository chat, FakeProfileRepository profile})>
_pumpShell(
  WidgetTester tester, {
  required Size size,
  BusinessProfile? profile,
  List<Conversation> conversations = const [],
  List<Callback> callbacks = const [],
  FakeFeedRepository? feed,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final profileRepo = FakeProfileRepository(existing: profile);
  final chat = FakeChatRepository(existing: conversations);
  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(
        gateway: FakeGateway(),
        loader: (_) async => const [BusinessMembership(businessId: 'biz-1', role: 'owner')],
      ),
      localeProvider.overrideWith(() => _EnLocaleController()),
      storageProvider.overrideWith((ref) async => FakeStorage()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      authUidProvider.overrideWithValue('user-1'),
      profileRepositoryProvider.overrideWithValue(profileRepo),
      notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
      chatRepositoryProvider.overrideWithValue(chat),
      callbackRepositoryProvider.overrideWithValue(FakeCallbackRepository(existing: callbacks)),
      teamRepositoryProvider.overrideWithValue(FakeTeamRepository(onDuty: true)),
      onDutyServiceMonitorProvider.overrideWithValue(FakeOnDutyServiceMonitor()),
      if (feed != null) feedRepositoryProvider.overrideWithValue(feed),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomeScreen(
          active: BusinessMembership(businessId: 'biz-1', role: 'owner'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container: container, chat: chat, profile: profileRepo);
}

void main() {
  testWidgets(
    'AC1/AC3: missing profile shows explicit unknown placeholders and contact-on-file wording',
    (tester) async {
      await _pumpShell(
        tester,
        size: const Size(1280, 1024),
        profile: null,
        conversations: [_conv('c1', unanswered: false), _conv('c2')],
      );

      expect(find.byType(ActiveChatView), findsOneWidget);
      expect(find.byType(VisitorContextPanel), findsOneWidget);
      expect(find.text('Business name not set'), findsWidgets);
      expect(find.text('No business address saved yet'), findsOneWidget);
      expect(find.text('Contact on file'), findsWidgets);
      expect(find.text('No contact on file'), findsNothing);
      expect(find.textContaining('0.3 mi'), findsNothing);
      expect(find.textContaining('Web Chat'), findsNothing);
      expect(find.textContaining('Cedar St. Optical'), findsNothing);
      expect(find.textContaining('412 Cedar St'), findsNothing);
      expect(find.textContaining('Verified'), findsNothing);

      // Queue filters use contact-on-file wording instead of identity claims.
      expect(find.text('Contact on file (1)'), findsOneWidget);
      expect(find.text('No contact (0)'), findsOneWidget);
    },
  );

  testWidgets('AC1: incoming callbacks are neutral and call sessions use the real business name', (
    tester,
  ) async {
    final result = await _pumpShell(
      tester,
      size: const Size(390, 844),
      profile: const BusinessProfile(name: 'Toko Uji', address: 'Jl. Merdeka 10'),
      conversations: [
        _conv('c1', contact: '', unanswered: false),
        _conv('c2'),
      ],
      callbacks: [_callback(note: 'Lens pickup')],
    );

    expect(find.byKey(const Key('incoming-call-banner')), findsOneWidget);
    expect(find.text('Lens pickup'), findsOneWidget);
    expect(find.textContaining('Verified'), findsNothing);

    await tester.tap(find.byKey(const Key('accept-call-btn')));
    await tester.pumpAndSettle();
    expect(find.byType(OnCallScreen), findsOneWidget);
    expect(find.text('Toko Uji'), findsOneWidget);
    expect(find.textContaining('Cedar St. Optical'), findsNothing);
    final session = result.container.read(voiceCallControllerProvider);
    expect(session?.businessName, 'Toko Uji');
    // Phone number present = contact on file, not a hardcoded identity claim.
    expect(session?.visitorVerified, isTrue);
  });

  testWidgets(
    'AC1/AC2: blank callback contact is not verified and missing address disables location sharing',
    (tester) async {
      final result = await _pumpShell(
        tester,
        size: const Size(390, 844),
        profile: const BusinessProfile(name: 'Toko Uji'),
        conversations: [
          _conv('c1', unanswered: false),
          _conv('c2', contact: ''),
        ],
        callbacks: [_callback(phone: '', note: '')],
      );

      expect(find.text('Incoming call'), findsOneWidget);
      expect(find.textContaining('Verified'), findsNothing);

      await tester.tap(find.byKey(const Key('queue-reply-c2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('toggle-attachment-sheet-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('attachment-sheet')), findsOneWidget);
      expect(find.textContaining('412 Cedar St'), findsNothing);

      await tester.tap(find.byKey(const Key('send-location-btn')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(result.chat.sent, isEmpty);
    },
  );

  testWidgets('AC2: sharing location sends the real profile address only', (tester) async {
    final result = await _pumpShell(
      tester,
      size: const Size(390, 844),
      profile: const BusinessProfile(name: 'Toko Uji', address: 'Jl. Merdeka 10'),
      conversations: [
        _conv('c1', unanswered: false),
        _conv('c2', contact: ''),
      ],
    );

    await tester.tap(find.byKey(const Key('queue-reply-c2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toggle-attachment-sheet-btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send-location-btn')));
    await tester.pumpAndSettle();

    expect(result.chat.sent, hasLength(1));
    expect(result.chat.sent.single.body, contains('Jl. Merdeka 10'));
    expect(result.chat.sent.single.body, isNot(contains('412 Cedar St')));
  });

  testWidgets('AC1: Feed publish uses the active business name and handle', (tester) async {
    final feed = FakeFeedRepository();
    await _pumpShell(
      tester,
      size: const Size(390, 844),
      profile: const BusinessProfile(name: 'Toko Uji'),
      feed: feed,
    );

    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-feed')));
    await tester.pumpAndSettle();
    expect(find.byType(FeedView), findsOneWidget);

    await tester.enterText(find.byKey(const Key('feed-composer-input')), 'Promo lensa');
    await tester.tap(find.byKey(const Key('feed-publish-btn')));
    await tester.pumpAndSettle();

    expect(feed.published, hasLength(1));
    expect(feed.published.single.authorName, 'Toko Uji');
    expect(feed.published.single.authorHandle, 'tokouji');
    expect(feedAuthorHandle('Toko Uji'), 'tokouji');
    expect(find.textContaining('Cedar St. Optical'), findsNothing);
  });

  testWidgets('AC1: Feed publish falls back to explicit unknown business name', (tester) async {
    final feed = FakeFeedRepository();
    await _pumpShell(tester, size: const Size(390, 844), profile: null, feed: feed);

    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-feed')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('feed-composer-input')), 'Promo');
    await tester.tap(find.byKey(const Key('feed-publish-btn')));
    await tester.pumpAndSettle();

    expect(feed.published.single.authorName, 'Business name not set');
    expect(feed.published.single.authorHandle, 'business');
    expect(find.textContaining('Cedar St. Optical'), findsNothing);
  });
}
