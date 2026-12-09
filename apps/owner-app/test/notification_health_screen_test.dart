// Notification health tests (TASK-MOB-008): bootstrap token sync +
// token_refreshed event (AC5), the health screen rows/test-push/guidance
// (AC1–AC3), the health_failed session event, and the persistent home
// warning (AC4) — all against fakes; the platform probe seam keeps the
// plugin wiring (TASK-OPS-004) out of the test surface.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/screens/notification_health_screen.dart';

import 'fakes.dart';

ProviderScope scope({
  required FakeNotificationProbe probe,
  required FakeNotificationRepository repo,
  required Widget child,
}) =>
    ProviderScope(
      overrides: [
        notificationProbeProvider.overrideWithValue(probe),
        notificationRepositoryProvider.overrideWithValue(repo),
        authUidProvider.overrideWithValue('user-1'),
        healthFailureLoggedProvider.overrideWith((ref) => false),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

Future<void> pumpHealth(WidgetTester tester,
    {required FakeNotificationProbe probe,
    required FakeNotificationRepository repo}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(scope(
    probe: probe,
    repo: repo,
    child: const NotificationHealthScreen(businessId: 'biz-1'),
  ));
  await tester.pumpAndSettle();
}

void main() {
  group('NotificationBootstrap (AC5)', () {
    test('registers a new token and logs token_refreshed once', () async {
      final repo = FakeNotificationRepository();
      final boot = NotificationBootstrap(repo, FixedTokenSource('tok-1'));
      final isNew = await boot.syncToken(
        userId: 'user-1',
        businessId: 'biz-1',
        platform: 'android',
        model: '22127PN0CG',
        osVersion: '14',
      );
      expect(isNew, isTrue);
      expect(repo.devices['tok-1']?['user_id'], 'user-1');
      expect(repo.appEvents.single.type, 'token_refreshed');
      expect(repo.appEvents.single.props['platform'], 'android');

      // Same token on the next app start: registered again, no new event.
      final second = await boot.syncToken(
        userId: 'user-1',
        businessId: 'biz-1',
        platform: 'android',
        model: '22127PN0CG',
        osVersion: '14',
      );
      expect(second, isFalse);
      expect(repo.appEvents, hasLength(1));
    });

    test('no token (source unwired) is a silent no-op', () async {
      final repo = FakeNotificationRepository();
      final boot = NotificationBootstrap(repo, FixedTokenSource(null));
      expect(
        await boot.syncToken(
          userId: 'user-1',
          businessId: 'biz-1',
          platform: 'android',
          model: '',
          osVersion: '',
        ),
        isFalse,
      );
      expect(repo.devices, isEmpty);
      expect(repo.appEvents, isEmpty);
    });

    test('a rotated token logs a second token_refreshed', () async {
      final repo = FakeNotificationRepository();
      final boot = NotificationBootstrap(repo, FixedTokenSource('tok-1'));
      await boot.syncToken(
          userId: 'u',
          businessId: 'b',
          platform: 'android',
          model: 'm',
          osVersion: '14');
      final rotated = NotificationBootstrap(repo, FixedTokenSource('tok-2'));
      expect(
        await rotated.syncToken(
            userId: 'u',
            businessId: 'b',
            platform: 'android',
            model: 'm',
            osVersion: '14'),
        isTrue,
      );
      expect(repo.appEvents, hasLength(2));
      expect(repo.devices.keys, containsAll(['tok-1', 'tok-2']));
    });
  });

  group('health screen (AC1–AC3)', () {
    testWidgets('shows per-check states, receipt line, guidance',
        (tester) async {
      final repo = FakeNotificationRepository();
      await repo.upsertDevice(
          userId: 'user-1',
          token: 'tok-1',
          platform: 'android',
          model: 'x',
          osVersion: '14');
      await pumpHealth(tester, probe: FakeNotificationProbe(), repo: repo);
      expect(find.text('Notification permission'), findsOneWidget);
      expect(find.text('Battery optimization exemption'), findsOneWidget);
      expect(find.text('Exact alarm & full screen'), findsOneWidget);
      expect(find.text('FCM token registered'), findsOneWidget);
      // All checks pass on this probe.
      expect(find.text('OK'), findsNWidgets(4));
      expect(find.textContaining('Last successful push:'), findsOneWidget);
      // Xiaomi guidance copy + settings entry.
      expect(find.text('Guide for Xiaomi / Redmi / Poco'), findsOneWidget);
      expect(find.textContaining('Security app'), findsOneWidget);
      expect(find.byKey(const Key('health-open-oem')), findsOneWidget);
    });

    testWidgets('unknown probe renders unknown states and hides OEM button',
        (tester) async {
      await pumpHealth(
        tester,
        probe: FakeNotificationProbe(supported: false),
        repo: FakeNotificationRepository(),
      );
      expect(find.text('Unknown'), findsNWidgets(4));
      expect(find.byKey(const Key('health-open-oem')), findsNothing);
      expect(find.byKey(const Key('health-test-push')), findsOneWidget);
    });

    testWidgets('failing checks are flagged and once-per-session '
        'health_failed event carries the brand', (tester) async {
      final repo = FakeNotificationRepository();
      await repo.upsertDevice(
          userId: 'user-1',
          token: 'tok-1',
          platform: 'android',
          model: 'x',
          osVersion: '14');
      await pumpHealth(
        tester,
        probe: FakeNotificationProbe(
            permission: false, battery: false, alarm: false),
        repo: repo,
      );
      expect(find.text('Needs fixing'), findsNWidgets(3));
      expect(repo.appEvents.single.type, 'notification_health_failed');
      expect(repo.appEvents.single.props['brand'], 'xiaomi');

      // Rebuilding unhealthy again does not re-log within the session.
      await pumpHealth(
        tester,
        probe: FakeNotificationProbe(permission: false),
        repo: repo,
      );
      expect(repo.appEvents, hasLength(1));
    });

    testWidgets('request-permission button probes and refreshes',
        (tester) async {
      final probe = FakeNotificationProbe(permission: false);
      final repo = FakeNotificationRepository();
      await pumpHealth(tester, probe: probe, repo: repo);
      await tester.tap(find.byKey(const Key('health-request-permission')));
      await tester.pumpAndSettle();
      expect(probe.permissionRequests, 1);
    });

    testWidgets('test push reports success and updates the receipt line',
        (tester) async {
      final repo = FakeNotificationRepository();
      await pumpHealth(tester, probe: FakeNotificationProbe(), repo: repo);
      final before = repo.testPushes;
      await tester.tap(find.byKey(const Key('health-test-push')));
      await tester.pumpAndSettle();
      expect(repo.testPushes, before + 1);
      expect(find.text('Test push sent. Check your notifications.'),
          findsOneWidget);
    });

    testWidgets('test push failure surfaces a retryable error',
        (tester) async {
      final repo = FakeNotificationRepository(testPushOk: false);
      await pumpHealth(tester, probe: FakeNotificationProbe(), repo: repo);
      await tester.tap(find.byKey(const Key('health-test-push')));
      await tester.pumpAndSettle();
      expect(find.text('Test push failed to send'), findsOneWidget);
    });

    testWidgets('OEM deep-link fallback tries the next entry point on error',
        (tester) async {
      final probe = FakeNotificationProbe(failFirstDeepLink: true);
      await pumpHealth(
          tester, probe: probe, repo: FakeNotificationRepository());
      await tester.tap(find.byKey(const Key('health-open-oem')));
      await tester.pumpAndSettle();
      // First (autostart) failed, second (battery) opened.
      expect(probe.openedLinks, hasLength(2));
      expect(probe.openedLinks.first.component,
          contains('com.miui.securitycenter'));
      expect(probe.openedLinks.last.component,
          contains('com.miui.powerkeeper'));
    });
  });

  group('home warning (AC4)', () {
    testWidgets('unhealthy device shows the persistent warning that opens '
        'the health screen', (tester) async {
      final probe = FakeNotificationProbe(permission: false);
      final repo = FakeNotificationRepository();
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(scope(
        probe: probe,
        repo: repo,
        child: const HomeScreen(
          active: BusinessMembership(
            businessId: 'biz-1',
            role: 'owner',
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home-health-warning')), findsOneWidget);
      expect(
          find.text(
              'Notifications may be delayed on this phone, tap to fix'),
          findsOneWidget);

      await tester
          .tap(find.byKey(const Key('home-health-warning')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationHealthScreen), findsOneWidget);
      // Opening it logged the once-per-session health_failed event.
      expect(repo.appEvents.single.type, 'notification_health_failed');
    });

    testWidgets('healthy or unknown devices show no warning',
        (tester) async {
      final repo = FakeNotificationRepository();
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(scope(
        probe: FakeNotificationProbe(),
        repo: repo,
        child: const HomeScreen(
          active: BusinessMembership(businessId: 'biz-1', role: 'owner'),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-health-warning')), findsNothing);

      // Unknown (unsupported probe): still quiet.
      await tester.pumpWidget(scope(
        probe: FakeNotificationProbe(supported: false),
        repo: repo,
        child: const HomeScreen(
          active: BusinessMembership(businessId: 'biz-1', role: 'owner'),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-health-warning')), findsNothing);
    });
  });
}
