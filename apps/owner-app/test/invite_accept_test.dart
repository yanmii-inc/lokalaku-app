// TASK-MOB-011 AC2 widget tests: the staff join path. A captured invite
// token routes the signed-out user into the join prompt (magic-link sign-in
// reuse) and the signed-in user into the membership confirmation; on
// success the gate lands on the staff home (inbox + notification health)
// with owner surfaces hidden, skipping business setup.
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
import 'package:lokalaku/screens/business_setup_screen.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/screens/login_screen.dart';
import 'package:lokalaku/services/invite_link_source.dart';
import 'fakes.dart';

class _FixedLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('id');
}

ProviderContainer _container({
  required FakeGateway gateway,
  required MembershipLoader loader,
  required FakeTeamRepository repo,
  String? pendingToken,
}) {
  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(gateway: gateway, loader: loader),
      localeProvider.overrideWith(() => _FixedLocaleController()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
      teamRepositoryProvider.overrideWithValue(repo),
      if (pendingToken != null) pendingInviteTokenProvider.overrideWith((ref) => pendingToken),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<void> _pumpApp(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: Locale('id'),
        home: AppRoot(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('deep-link token + signed out: join prompt opens sign-in', (tester) async {
    final container = _container(
      gateway: FakeGateway(),
      repo: FakeTeamRepository(),
      loader: (_) async => const [],
      pendingToken: 'tok-1',
    );
    await _pumpApp(tester, container);

    expect(find.byKey(const Key('invite-join-signin')), findsOneWidget);
    expect(
      find.text('Kamu diundang bergabung ke tim mitra. Masuk dulu untuk melanjutkan.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('invite-join-signin')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byKey(const Key('invite-join-signin')), findsNothing);
  });

  testWidgets('signed in: confirm membership -> accept -> staff home skips setup', (tester) async {
    final gateway = FakeGateway();
    final repo = FakeTeamRepository();
    final container = _container(
      gateway: gateway,
      repo: repo,
      loader: (_) async => const [BusinessMembership(businessId: 'biz-invited', role: 'staff')],
      pendingToken: 'tok-1',
    );
    await _pumpApp(tester, container);

    gateway.emitSignedIn('user-9');
    await tester.pumpAndSettle();

    // The signed-in invitee confirms before the RPC fires (AC2).
    expect(find.byKey(const Key('invite-accept-title')), findsOneWidget);
    expect(find.byKey(const Key('invite-accept-confirm')), findsOneWidget);

    await tester.tap(find.byKey(const Key('invite-accept-confirm')));
    await tester.pumpAndSettle();

    expect(repo.accepted, ['tok-1']);
    expect(container.read(pendingInviteTokenProvider), isNull);
    // Staff home: inbox + notification health, owner surfaces hidden.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byKey(const Key('shell-nav-chats')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-health')), findsOneWidget);
    expect(find.byKey(const Key('home-team')), findsNothing);
    expect(find.byKey(const Key('home-edit-profile')), findsNothing);
    expect(find.byKey(const Key('home-publish')), findsNothing);
    expect(find.byKey(const Key('home-settings')), findsNothing);
  });

  testWidgets('accept failure surfaces the error; dismiss clears the gate', (tester) async {
    final gateway = FakeGateway();
    final repo = FakeTeamRepository(acceptError: true);
    final container = _container(
      gateway: gateway,
      repo: repo,
      loader: (_) async => const [],
      pendingToken: 'tok-2',
    );
    await _pumpApp(tester, container);

    gateway.emitSignedIn('user-9');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('invite-accept-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invite-accept-error')), findsOneWidget);
    expect(repo.accepted, isEmpty);

    await tester.tap(find.byKey(const Key('invite-accept-dismiss')));
    await tester.pumpAndSettle();
    expect(container.read(pendingInviteTokenProvider), isNull);
    // Still signed in with no membership: the gate shows business setup.
    expect(find.byType(BusinessSetupScreen), findsOneWidget);
  });
}
