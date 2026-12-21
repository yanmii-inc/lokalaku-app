// Business setup (TASK-MOB-003): the name goes to create_business and the
// membership reload re-routes the gate; failures surface a localized snack.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderContainer, UncontrolledProviderScope;
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/data/profile_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/business_setup_screen.dart';

import 'fakes.dart';

/// Pumps the setup screen against a shared container whose membership
/// controller has already done its gate-style initial load — reload()
/// (fired after create_business) only works on top of that.
Future<FakeProfileRepository> pumpSetup(
  WidgetTester tester, {
  required MembershipLoader loader,
  FakeProfileRepository? repo,
}) async {
  final repository = repo ?? FakeProfileRepository();
  final container = ProviderContainer(
    overrides: [
      profileRepositoryProvider.overrideWithValue(repository),
      membershipLoaderProvider.overrideWithValue(loader),
    ],
  );
  addTearDown(container.dispose);
  await container.read(membershipControllerProvider.notifier).load('user-1');
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BusinessSetupScreen(),
      ),
    ),
  );
  return repository;
}

void main() {
  testWidgets('create calls the RPC and reloads memberships', (tester) async {
    final loaderCalls = <String>[];
    final repo = await pumpSetup(
      tester,
      loader: (userId) {
        loaderCalls.add(userId);
        return Future.value(const [BusinessMembership(businessId: 'biz-new', role: 'owner')]);
      },
    );
    await tester.enterText(find.byKey(const Key('setup-name')), 'Warung Baru');
    await tester.tap(find.byKey(const Key('setup-create')));
    await tester.pumpAndSettle();
    expect(repo.createdNames, ['Warung Baru']);
    // gate's initial load + the post-create reload
    expect(loaderCalls, hasLength(2));
  });

  testWidgets('create failure shows a localized snack, no reload', (tester) async {
    final loaderCalls = <String>[];
    final repo = await pumpSetup(
      tester,
      repo: FakeProfileRepository(createError: Exception('28000')),
      loader: (userId) {
        loaderCalls.add(userId);
        return Future.value(const <BusinessMembership>[]);
      },
    );
    await tester.enterText(find.byKey(const Key('setup-name')), 'Warung Baru');
    await tester.tap(find.byKey(const Key('setup-create')));
    await tester.pumpAndSettle();
    expect(repo.createdNames, isEmpty);
    expect(loaderCalls, hasLength(1)); // initial gate load only, no reload
    expect(find.textContaining('Failed to create partner'), findsOneWidget);
  });
}
