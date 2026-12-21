// TASK-MOB-011 AC4 + AC5 widget tests: the staff home hides owner-only
// surfaces (profile edit, generate, publish, insights, settings, team) and
// offers inbox + notification health + self-leave; leaving confirms first
// and returns the account to the signed-out state.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'fakes.dart';

class _FixedLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('id');
}

Future<void> _pumpHome(
  WidgetTester tester, {
  required FakeGateway gateway,
  required FakeTeamRepository repo,
  required MembershipLoader loader,
  required String role,
}) async {
  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(gateway: gateway, loader: loader),
      localeProvider.overrideWith(() => _FixedLocaleController()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
      teamRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: const Locale('id'),
        home: HomeScreen(
          active: BusinessMembership(businessId: 'biz-1', role: role),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('staff home hides owner-only surfaces', (tester) async {
    await _pumpHome(
      tester,
      gateway: FakeGateway(),
      repo: FakeTeamRepository(),
      role: 'staff',
      loader: (_) async => const [BusinessMembership(businessId: 'biz-1', role: 'staff')],
    );

    expect(find.byKey(const Key('shell-nav-chats')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-health')), findsOneWidget);
    expect(find.byKey(const Key('home-leave')), findsOneWidget);
    expect(find.byKey(const Key('home-team')), findsNothing);
    expect(find.byKey(const Key('home-edit-profile')), findsNothing);
    expect(find.byKey(const Key('home-generate')), findsNothing);
    expect(find.byKey(const Key('home-publish')), findsNothing);
    expect(find.byKey(const Key('home-insights')), findsNothing);
    expect(find.byKey(const Key('home-settings')), findsNothing);
  });

  testWidgets('staff self-leave: confirmation, then leave + sign-out', (tester) async {
    final gateway = FakeGateway();
    // The loader mirrors the server truth: once the fake repo records the
    // leave, no memberships remain and the app signs the user out instead
    // of dead-ending in the owner setup flow.
    final repo = FakeTeamRepository();
    await _pumpHome(
      tester,
      gateway: gateway,
      repo: repo,
      role: 'staff',
      loader: (_) async => repo.left.isEmpty
          ? const [BusinessMembership(businessId: 'biz-1', role: 'staff')]
          : const [],
    );

    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-leave')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('leave-confirm-dialog')), findsOneWidget);
    expect(find.text('Tinggalkan mitra ini?'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('leave-confirm-dialog')),
        matching: find.textContaining('langsung berakhir'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('leave-confirm-button')));
    await tester.pumpAndSettle();
    expect(repo.left, ['biz-1']);
    expect(gateway.signOuts, 1);
  });

  testWidgets('staff leave cancelled at the dialog does not call the RPC', (tester) async {
    final gateway = FakeGateway();
    final repo = FakeTeamRepository();
    await _pumpHome(
      tester,
      gateway: gateway,
      repo: repo,
      role: 'staff',
      loader: (_) async => const [BusinessMembership(businessId: 'biz-1', role: 'staff')],
    );

    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-leave')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('leave-cancel')));
    await tester.pumpAndSettle();
    expect(repo.left, isEmpty);
    expect(gateway.signOuts, 0);
  });

  testWidgets('owner home shows the team entry instead of staff extras', (tester) async {
    await _pumpHome(
      tester,
      gateway: FakeGateway(),
      repo: FakeTeamRepository(),
      role: 'owner',
      loader: (_) async => const [BusinessMembership(businessId: 'biz-1', role: 'owner')],
    );

    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-team')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('home-team')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-health')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('home-health')), findsOneWidget);
    expect(find.byKey(const Key('home-leave')), findsNothing);
  });
}
