// TASK-MOB-054 tests: localized shell/queue/chat/dossier/hub copy, explicit
// language menu, and locale-aware time formatting for Indonesian and English.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/profile_models.dart';
import 'package:lokalaku/data/profile_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/active_chat_view.dart';
import 'package:lokalaku/screens/feed_view.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/screens/waiting_line_view.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';

import 'fakes.dart';

class _LocaleController extends LocaleController {
  _LocaleController(this.initial);

  final Locale initial;

  @override
  Future<Locale?> build() async => initial;
}

Conversation _conv(String id) => Conversation(
  id: id,
  businessId: 'biz-1',
  visitorId: 'vis-$id',
  status: 'open',
  visitorName: 'Siti Aminah',
  visitorContact: '+62812000000',
  unreadOwner: true,
  unanswered: true,
  lastMessageAt: DateTime.now().toUtc().subtract(const Duration(minutes: 4)),
  createdAt: DateTime.now().toUtc().subtract(const Duration(minutes: 6)),
);

class _LocaleShell extends ConsumerWidget {
  const _LocaleShell({required this.role});

  final String role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider).valueOrNull ?? const Locale('id');
    return MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: HomeScreen(
        active: BusinessMembership(businessId: 'biz-1', role: role),
      ),
    );
  }
}

Future<({FakeChatRepository chat, ProviderContainer container})> _pumpShell(
  WidgetTester tester, {
  required Locale locale,
  String role = 'owner',
  Size size = const Size(1280, 1024),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final chat = FakeChatRepository(existing: [_conv('c1')]);
  chat.messagesByConversation['c1'] = [
    ChatMessage(
      id: 'm1',
      conversationId: 'c1',
      sender: 'visitor',
      body: 'Halo, apakah lensa saya sudah siap?',
      createdAt: DateTime(2026, 12, 18, 14, 5),
    ),
  ];
  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(
        gateway: FakeGateway(),
        loader: (_) async => [BusinessMembership(businessId: 'biz-1', role: role)],
      ),
      localeProvider.overrideWith(() => _LocaleController(locale)),
      storageProvider.overrideWith((ref) async => FakeStorage()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      authUidProvider.overrideWithValue('user-1'),
      profileRepositoryProvider.overrideWithValue(
        FakeProfileRepository(
          existing: const BusinessProfile(name: 'Toko Kaca Mata', address: 'Jl. Merdeka 1'),
        ),
      ),
      notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
      chatRepositoryProvider.overrideWithValue(chat),
      teamRepositoryProvider.overrideWithValue(FakeTeamRepository(onDuty: true)),
      onDutyServiceMonitorProvider.overrideWithValue(FakeOnDutyServiceMonitor()),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: _LocaleShell(role: role),
    ),
  );
  await tester.pumpAndSettle();
  return (chat: chat, container: container);
}

void main() {
  group('locale-aware time helpers', () {
    final id = lookupAppLocalizations(const Locale('id'));
    final en = lookupAppLocalizations(const Locale('en'));

    test('Indonesian uses 24-hour clock and Hari ini/Sekarang labels', () {
      final dt = DateTime(2026, 12, 18, 14, 5);
      expect(counterlineUses24Hour(const Locale('id')), isTrue);
      expect(formatCounterlineClock(dt, use24Hour: true), '14:05');
      expect(formatCounterlineChatStamp(dt, id, use24Hour: true), 'Hari ini · 14:05');
      expect(formatCounterlineChatStamp(null, id, use24Hour: true), 'Hari ini');
      expect(id.timeJustNow, 'Sekarang');

      final now = DateTime(2026, 12, 18, 14, 5);
      expect(
        formatCounterlineWait(now.subtract(const Duration(seconds: 20)), now: now, l10n: id),
        'Sekarang',
      );
      expect(formatCounterlineWait(null, l10n: id), 'Sekarang');
      expect(
        formatFeedRelativeTime(now.subtract(const Duration(seconds: 20)), now: now, l10n: id),
        'Sekarang',
      );
      expect(
        formatCounterlineWait(now.subtract(const Duration(minutes: 4)), now: now, l10n: id),
        '4m',
      );
    });

    test('English uses 12-hour clock and Today/Just now labels', () {
      final dt = DateTime(2026, 12, 18, 14, 5);
      expect(counterlineUses24Hour(const Locale('en')), isFalse);
      expect(formatCounterlineClock(dt, use24Hour: false), '2:05 PM');
      expect(formatCounterlineChatStamp(dt, en, use24Hour: false), 'Today · 2:05 PM');
      expect(formatCounterlineChatStamp(null, en, use24Hour: false), 'Today');
      expect(en.timeJustNow, 'Just now');

      final now = DateTime(2026, 12, 18, 14, 5);
      expect(
        formatCounterlineWait(now.subtract(const Duration(seconds: 20)), now: now, l10n: en),
        'Just now',
      );
      expect(formatCounterlineWait(null, l10n: en), 'Just now');
      expect(
        formatFeedRelativeTime(now.subtract(const Duration(seconds: 20)), now: now, l10n: en),
        'Just now',
      );
      expect(
        formatCounterlineWait(now.subtract(const Duration(minutes: 4)), now: now, l10n: en),
        '4m',
      );
    });
  });

  testWidgets('default id shell renders Indonesian end to end', (tester) async {
    await _pumpShell(tester, locale: const Locale('id'));

    expect(find.byType(WaitingLineView), findsOneWidget);
    expect(find.byType(ActiveChatView), findsOneWidget);
    expect(find.byType(VisitorContextPanel), findsOneWidget);
    expect(find.text('Ketersediaan loket'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Antrean'), findsOneWidget);
    expect(
      find.text('Ketik pengunjung untuk chat, atau tangani permintaan callback'),
      findsNothing,
    );
    expect(
      find.text('Ketuk pengunjung untuk chat, atau tangani permintaan callback.'),
      findsOneWidget,
    );
    expect(find.text('Chat Aktif'), findsOneWidget);
    expect(find.text('Pesan untuk Siti Aminah...'), findsOneWidget);
    expect(find.text('Hari ini · 14:05'), findsOneWidget);
    expect(find.text('Status chat'), findsOneWidget);
    expect(find.text('Saluran'), findsOneWidget);
    expect(find.text('Belum tercatat'), findsOneWidget);
    expect(find.text('Lokasi Dibagikan'), findsOneWidget);
    expect(find.text('Media Dibagikan'), findsOneWidget);
    expect(find.text('Waiting Line'), findsNothing);
    expect(find.text('Counter availability'), findsNothing);
    expect(find.text('Today · 2:05 PM'), findsNothing);

    // Mobile bottom navigation is Indonesian as well.
    await tester.tap(find.byKey(const Key('rail-nav-shop')));
    await tester.pumpAndSettle();
    expect(find.text('Kehadiran Mitra & Situs'), findsOneWidget);
  });

  testWidgets('en locale keeps shell/chat/dossier copy in English', (tester) async {
    await _pumpShell(tester, locale: const Locale('en'));

    expect(find.text('Counter availability'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Waiting Line'), findsOneWidget);
    expect(find.text('Active Chat'), findsOneWidget);
    expect(find.text('Message Siti Aminah...'), findsOneWidget);
    expect(find.text('Today · 2:05 PM'), findsOneWidget);
    expect(find.text('Chat Status'), findsOneWidget);
    expect(find.text('Channel'), findsOneWidget);
    expect(find.text('Not recorded'), findsOneWidget);
    expect(find.text('Shared Location'), findsOneWidget);
    expect(find.text('Shared Media'), findsOneWidget);
    expect(find.text('Antrean'), findsNothing);
  });

  testWidgets('language menu shows explicit options, checkmark, and switches locale', (
    tester,
  ) async {
    await _pumpShell(tester, locale: const Locale('id'), size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();

    expect(find.text('ID'), findsNothing);
    expect(find.text('EN'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('language-menu-btn')),
      240,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('shop-presence-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('language-menu-btn')), findsOneWidget);

    await tester.tap(find.byKey(const Key('language-menu-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Bahasa Indonesia'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);

    Semantics optionSemantics(String key, String label) {
      final finder = find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label == label,
        ),
      );
      expect(finder, findsOneWidget);
      return tester.widget<Semantics>(finder);
    }

    final idOption = optionSemantics('language-option-id', 'Bahasa Indonesia');
    expect(idOption.properties.selected, isTrue);
    final enOption = optionSemantics('language-option-en', 'English');
    expect(enOption.properties.selected, isFalse);

    await tester.tap(find.byKey(const Key('language-option-en')));
    await tester.pumpAndSettle();
    expect(find.text('Partner Tools'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.byKey(const Key('language-menu-btn')));
    await tester.pumpAndSettle();
    final idOptionAfter = optionSemantics('language-option-id', 'Bahasa Indonesia');
    expect(idOptionAfter.properties.selected, isFalse);
    final enOptionAfter = optionSemantics('language-option-en', 'English');
    expect(enOptionAfter.properties.selected, isTrue);
  });
}
