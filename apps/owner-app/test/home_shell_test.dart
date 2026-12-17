// TASK-MOB-045 shell tests: mobile bottom bar vs desktop deep-pine rail,
// numeric waiting-line badge, Online/Away status toggle, role-gated
// management entries, and demo banner access.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/demo/demo_mode.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';

import 'fakes.dart';

class _FixedLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('en');
}

Callback _callback(String id, {String status = 'new'}) => Callback(
  id: id,
  businessId: 'biz-1',
  name: 'Visitor $id',
  phone: '+62812000000',
  status: status,
);

Future<({FakeTeamRepository team, ProviderContainer container})> _pumpShell(
  WidgetTester tester, {
  required String role,
  required Size size,
  bool onDuty = false,
  List<Callback> callbacks = const [],
  DemoRole? demoRole,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final team = FakeTeamRepository(onDuty: onDuty);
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
  testWidgets('mobile (< 840dp) renders light bottom nav with numeric badge', (tester) async {
    await _pumpShell(
      tester,
      role: 'owner',
      size: const Size(390, 844),
      callbacks: [
        _callback('cb-1'),
        _callback('cb-2'),
        _callback('cb-3', status: 'handled'),
      ],
    );

    expect(find.byKey(const Key('home-shell-mobile')), findsOneWidget);
    expect(find.byKey(const Key('shell-bottom-nav')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-rail')), findsNothing);
    expect(find.byKey(const Key('shell-nav-active-chat')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-waiting-line')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-customers')), findsOneWidget);

    expect(find.text('Active Chat'), findsWidgets);
    expect(find.text('Waiting Line'), findsWidgets);
    expect(find.text('Customers'), findsWidgets);

    final badge = find.byKey(const Key('waiting-line-badge'));
    expect(badge, findsOneWidget);
    expect(find.descendant(of: badge, matching: find.text('2')), findsOneWidget);

    // Selecting the waiting tab updates the stage summary.
    await tester.tap(find.byKey(const Key('shell-nav-waiting-line')));
    await tester.pumpAndSettle();
    expect(find.text('2 waiting'), findsOneWidget);
  });

  testWidgets('mobile top bar renders Online/Away toggle and writes on tap', (tester) async {
    final result = await _pumpShell(
      tester,
      role: 'staff',
      size: const Size(390, 844),
      onDuty: true,
    );

    expect(find.byKey(const Key('home-on-duty')), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Away'), findsNothing);

    await tester.tap(find.byKey(const Key('home-on-duty')));
    await tester.pumpAndSettle();

    expect(result.team.onDutyWrites, [false]);
    expect(find.text('Away'), findsOneWidget);
    expect(find.text('Online'), findsNothing);
  });

  testWidgets('desktop/tablet (>= 840dp) renders deep-pine rail and panes', (tester) async {
    await _pumpShell(
      tester,
      role: 'owner',
      size: const Size(1280, 900),
      callbacks: [_callback('cb-1')],
    );

    expect(find.byKey(const Key('home-shell-desktop')), findsOneWidget);
    expect(find.byKey(const Key('shell-bottom-nav')), findsNothing);
    final rail = tester.widget<Container>(find.byKey(const Key('shell-nav-rail')));
    expect(rail.color, const Color(0xFF0E4D36));
    expect(find.byKey(const Key('shell-queue-pane')), findsOneWidget);
    expect(find.byKey(const Key('shell-center-stage')), findsOneWidget);
    expect(find.byKey(const Key('shell-context-pane')), findsOneWidget);
  });

  testWidgets('narrow desktop keeps queue + stage and drops the right pane', (tester) async {
    await _pumpShell(tester, role: 'owner', size: const Size(900, 900));
    expect(find.byKey(const Key('shell-nav-rail')), findsOneWidget);
    expect(find.byKey(const Key('shell-queue-pane')), findsOneWidget);
    expect(find.byKey(const Key('shell-center-stage')), findsOneWidget);
    expect(find.byKey(const Key('shell-context-pane')), findsNothing);
  });

  testWidgets('owner desktop rail exposes owner management destinations', (tester) async {
    await _pumpShell(tester, role: 'owner', size: const Size(1280, 900));

    expect(find.byKey(const Key('home-edit-profile')), findsOneWidget);
    expect(find.byKey(const Key('home-photos')), findsOneWidget);
    expect(find.byKey(const Key('home-generate')), findsOneWidget);
    expect(find.byKey(const Key('home-publish')), findsOneWidget);
    expect(find.byKey(const Key('home-team')), findsOneWidget);
    expect(find.byKey(const Key('home-insights')), findsOneWidget);
    expect(find.byKey(const Key('home-settings')), findsOneWidget);
    expect(find.byKey(const Key('home-health')), findsNothing);
    expect(find.byKey(const Key('home-leave')), findsNothing);
  });

  testWidgets('staff desktop rail hides owner tools and keeps staff entries', (tester) async {
    await _pumpShell(tester, role: 'staff', size: const Size(1280, 900));

    expect(find.byKey(const Key('shell-nav-active-chat')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-waiting-line')), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-customers')), findsOneWidget);
    expect(find.byKey(const Key('home-health')), findsOneWidget);
    expect(find.byKey(const Key('home-leave')), findsOneWidget);
    expect(find.byKey(const Key('home-edit-profile')), findsNothing);
    expect(find.byKey(const Key('home-photos')), findsNothing);
    expect(find.byKey(const Key('home-generate')), findsNothing);
    expect(find.byKey(const Key('home-publish')), findsNothing);
    expect(find.byKey(const Key('home-team')), findsNothing);
    expect(find.byKey(const Key('home-insights')), findsNothing);
    expect(find.byKey(const Key('home-settings')), findsNothing);
  });

  testWidgets('demo-mode banner remains accessible inside the shell', (tester) async {
    await _pumpShell(tester, role: 'staff', size: const Size(390, 844), demoRole: DemoRole.staff);

    expect(find.byKey(const Key('demo-banner')), findsOneWidget);
    expect(find.textContaining('Demo mode'), findsOneWidget);
  });
}
