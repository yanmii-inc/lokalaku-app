// TASK-MOB-045 Counterline shell tests: mobile light bottom bar vs desktop
// light 76px navigation rail, 4 icon-only destinations (Chats, Calls, Customers,
// Shop), Waiting Line + Active Chat 3-pane workspace, Online/Away toggle, and
// role-gated Shop management hub.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/demo/demo_mode.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/active_chat_view.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/screens/waiting_line_view.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';

import 'fakes.dart';

class _FixedLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('en');
}

Conversation _conv(String id, {bool unanswered = true}) => Conversation(
  id: id,
  businessId: 'biz-1',
  visitorId: 'vis-$id',
  status: 'open',
  visitorName: 'Visitor $id',
  visitorContact: '+62812000000',
  unreadOwner: unanswered,
  unanswered: unanswered,
  lastMessageAt: DateTime.now().toUtc().subtract(const Duration(minutes: 2)),
  createdAt: DateTime.now().toUtc().subtract(const Duration(minutes: 4)),
);

Future<({FakeTeamRepository team, ProviderContainer container})> _pumpShell(
  WidgetTester tester, {
  required String role,
  required Size size,
  bool onDuty = true,
  List<Conversation> conversations = const [],
  List<Callback> callbacks = const [],
  DemoRole? demoRole,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final team = FakeTeamRepository(onDuty: onDuty);
  final chat = FakeChatRepository(existing: conversations);
  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(
        gateway: FakeGateway(),
        loader: (_) async => [BusinessMembership(businessId: 'biz-1', role: role)],
      ),
      localeProvider.overrideWith(() => _FixedLocaleController()),
      storageProvider.overrideWith((ref) async => FakeStorage()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
      chatRepositoryProvider.overrideWithValue(chat),
      callbackRepositoryProvider.overrideWithValue(FakeCallbackRepository(existing: callbacks)),
      teamRepositoryProvider.overrideWithValue(team),
      onDutyServiceMonitorProvider.overrideWithValue(FakeOnDutyServiceMonitor()),
      if (demoRole != null)
        demoSessionProvider.overrideWith((ref) {
          final controller = DemoSessionController();
          controller.enter(demoRole);
          return controller;
        }),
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
        home: HomeScreen(
          active: BusinessMembership(businessId: 'biz-1', role: role),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (team: team, container: container);
}

void main() {
  testWidgets('mobile (< 840dp) renders light 4-icon bottom nav and Waiting Line', (tester) async {
    await _pumpShell(
      tester,
      role: 'owner',
      size: const Size(390, 844),
      conversations: [
        _conv('c1', unanswered: true),
        _conv('c2', unanswered: true),
        _conv('c3', unanswered: false),
      ],
    );

    expect(find.byKey(const Key('home-shell-mobile')), findsOneWidget);
    expect(find.byKey(const Key('shell-bottom-nav')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-rail')), findsNothing);
    expect(find.byKey(const Key('shell-nav-chats')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-calls')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-customers')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-shop')), findsOneWidget);

    expect(find.byType(WaitingLineView), findsOneWidget);
    expect(find.text('Waiting Line'), findsOneWidget);

    final badge = find.byKey(const Key('waiting-line-badge'));
    expect(badge, findsOneWidget);
    expect(find.descendant(of: badge, matching: find.text('2')), findsOneWidget);

    // Tapping a waiting visitor opens Active Chat inside the same shell.
    await tester.tap(find.byKey(const Key('queue-reply-c1')));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveChatView), findsOneWidget);
    expect(find.byKey(const Key('shell-bottom-nav')), findsOneWidget);
  });

  testWidgets('mobile Waiting Line toggles Counter availability Online/Away', (tester) async {
    final result = await _pumpShell(
      tester,
      role: 'staff',
      size: const Size(390, 844),
      onDuty: true,
    );

    expect(find.byKey(const Key('counter-availability-toggle')), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);

    await tester.tap(find.byKey(const Key('counter-availability-toggle')));
    await tester.pumpAndSettle();

    expect(result.team.onDutyWrites, [false]);
  });

  testWidgets('desktop (>= 840dp) renders light 76px rail and 3-pane workspace', (tester) async {
    await _pumpShell(
      tester,
      role: 'owner',
      size: const Size(1280, 1024),
      conversations: [_conv('c1'), _conv('c2', unanswered: false)],
    );

    expect(find.byKey(const Key('home-shell-desktop')), findsOneWidget);
    expect(find.byKey(const Key('shell-bottom-nav')), findsNothing);
    expect(find.byKey(const Key('shell-nav-rail')), findsOneWidget);
    expect(find.byType(WaitingLineView), findsOneWidget);
    expect(find.byType(ActiveChatView), findsOneWidget);
    expect(find.byType(VisitorContextPanel), findsOneWidget);
  });

  testWidgets('narrow desktop (840-1099dp) drops right context pane', (tester) async {
    await _pumpShell(
      tester,
      role: 'owner',
      size: const Size(900, 900),
      conversations: [_conv('c1')],
    );

    expect(find.byKey(const Key('shell-nav-rail')), findsOneWidget);
    expect(find.byType(WaitingLineView), findsOneWidget);
    expect(find.byType(ActiveChatView), findsOneWidget);
    expect(find.byType(VisitorContextPanel), findsNothing);
  });

  testWidgets('Shop tab preserves owner vs staff role gating per PRD §5.10', (tester) async {
    await _pumpShell(tester, role: 'owner', size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    expect(find.text('Shop & Counter'), findsOneWidget);
    expect(find.text('Team'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('staff Shop tab hides owner tools and keeps staff controls', (tester) async {
    await _pumpShell(tester, role: 'staff', size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    expect(find.text('Shop & Counter'), findsOneWidget);
    expect(find.text('Notification health'), findsOneWidget);
    expect(find.text('Team'), findsNothing);
    expect(find.text('Settings'), findsNothing);
  });
}
