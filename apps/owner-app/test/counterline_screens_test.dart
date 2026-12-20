// TASK-MOB-049 Counterline restyle tests: login, business setup, insights,
// publish, photos, team, settings and the demo shell/preview render
// Counterline surfaces, custom icons and tonal empty/error states.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/insights_repository.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/data/profile_models.dart';
import 'package:lokalaku/data/profile_repository.dart';
import 'package:lokalaku/data/publish_repository.dart';
import 'package:lokalaku/data/settings_repository.dart';
import 'package:lokalaku/data/team_models.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/demo/demo_fixtures.dart';
import 'package:lokalaku/demo/demo_mode.dart';
import 'package:lokalaku/demo/demo_repositories.dart';
import 'package:lokalaku/demo/demo_shell.dart';
import 'package:lokalaku/demo/demo_site_preview.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/features/insights/insights_screen.dart';
import 'package:lokalaku/features/publish/publish_screen.dart';
import 'package:lokalaku/features/settings/settings_screen.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/business_setup_screen.dart';
import 'package:lokalaku/screens/login_screen.dart';
import 'package:lokalaku/screens/photos_screen.dart';
import 'package:lokalaku/screens/team_screen.dart';

import 'fakes.dart';

class _ErrorInsightsRepository implements InsightsRepository {
  @override
  Future<WeeklyInsights> load(String businessId) async => throw Exception('offline');
}

class _EmptyPublishRepository implements PublishRepository {
  @override
  Future<SiteState?> load(String businessId) async => null;

  @override
  Future<void> publish(String businessId) async {}

  @override
  Future<void> unpublish(String businessId) async {}
}

class _FakeSettingsRepository implements SettingsRepository {
  @override
  Future<AutoReplySettings> loadAutoReply(String businessId) async =>
      const AutoReplySettings(autoreplyText: '', expectedReplyMinutes: 30);

  @override
  Future<void> saveAutoReply(String businessId, AutoReplySettings settings) async {}

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async => const [];

  @override
  Future<void> addQuickReply(String businessId, QuickReply reply) async {}

  @override
  Future<void> deleteQuickReply(String replyId) async {}

  @override
  Future<List<BlockedVisitor>> blockedVisitors(String businessId) async => const [];

  @override
  Future<void> setVisitorBlocked(String visitorId, bool blocked) async {}

  @override
  Future<void> deleteBusiness(String businessId) async {}
}

Widget _app(Widget home, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

DemoSession _demoSession(DemoRole role) =>
    DemoSession(role: role, store: DemoFixtureStore(), generation: 1);

void main() {
  testWidgets('login renders Counterline surfaces and an error surface', (tester) async {
    await tester.pumpWidget(
      _app(
        const LoginScreen(),
        overrides: baseOverrides(gateway: FakeGateway(), loader: (_) async => const []),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSurface), findsWidgets);
    expect(find.byType(CounterlineIcon), findsWidgets);
    final heading = tester.widget<Text>(find.text('Lokalaku'));
    expect(heading.style?.fontFamily, AppTypography.displayFamily);

    await tester.enterText(find.byType(TextField), ' ');
    await tester.tap(find.byKey(const Key('login-send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-error')), findsOneWidget);
    expect(find.textContaining('Sign-in failed'), findsOneWidget);
  });

  testWidgets('business setup renders Counterline card and create failure', (tester) async {
    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(createError: Exception('boom')),
        ),
        membershipLoaderProvider.overrideWithValue((_) async => const []),
      ],
    );
    addTearDown(container.dispose);
    await container.read(membershipControllerProvider.notifier).load('user-1');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const BusinessSetupScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSurface), findsWidgets);
    expect(find.byType(CounterlineIcon), findsWidgets);
    await tester.enterText(find.byKey(const Key('setup-name')), 'Warung Baru');
    await tester.tap(find.byKey(const Key('setup-create')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Failed to create business'), findsOneWidget);
  });

  testWidgets('insights load error uses the Counterline empty state', (tester) async {
    await tester.pumpWidget(
      _app(
        const InsightsScreen(businessId: 'biz-1'),
        overrides: [insightsRepositoryProvider.overrideWithValue(_ErrorInsightsRepository())],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppEmptyState), findsOneWidget);
    expect(find.byType(CounterlineIcon), findsWidgets);
    expect(find.byKey(const Key('insights-error')), findsOneWidget);
    expect(find.byKey(const Key('insights-retry')), findsOneWidget);
    expect(find.text('Failed to load insights.'), findsOneWidget);
  });

  testWidgets('publish with no site shows the Counterline empty state', (tester) async {
    await tester.pumpWidget(
      _app(
        const PublishScreen(businessId: 'biz-1'),
        overrides: [
          publishRepositoryProvider.overrideWithValue(_EmptyPublishRepository()),
          configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('publish-empty')), findsOneWidget);
    expect(find.byType(AppEmptyState), findsOneWidget);
    expect(find.byType(CounterlineIcon), findsWidgets);
    expect(find.textContaining('No site yet'), findsOneWidget);
  });

  testWidgets('photos with no photos shows the Counterline empty state', (tester) async {
    await tester.pumpWidget(
      _app(
        const PhotosScreen(businessId: 'biz-1'),
        overrides: [
          photoRepositoryProvider.overrideWithValue(FakePhotoRepository()),
          supabaseUrlProvider.overrideWithValue('https://supabase.test'),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('photos-empty')), findsOneWidget);
    expect(find.byType(AppSurface), findsWidgets);
    expect(find.byType(CounterlineIcon), findsWidgets);
    expect(find.text('No photos yet.'), findsOneWidget);
  });

  testWidgets('settings sections render Counterline cards and empty states', (tester) async {
    await tester.pumpWidget(
      _app(
        const SettingsScreen(businessId: 'biz-1'),
        overrides: [settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository())],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSurface), findsWidgets);
    expect(find.byType(CounterlineIcon), findsWidgets);
    expect(find.byKey(const Key('settings-autoreply-card')), findsOneWidget);
    expect(find.byKey(const Key('settings-quick-replies-empty')), findsOneWidget);
    expect(find.byKey(const Key('settings-blocked-empty')), findsOneWidget);
    expect(find.text('No quick replies yet.'), findsOneWidget);
    expect(find.text('No blocked visitors.'), findsOneWidget);
  });

  testWidgets('team screen renders Counterline member cards and badges', (tester) async {
    final repo = FakeTeamRepository(
      existingMembers: [
        TeamMember(
          userId: 'owner-1',
          displayName: 'Sari',
          role: 'owner',
          onDuty: true,
          joinedAt: DateTime.utc(2026, 1, 1),
          activity: const MemberActivity(),
          notificationHealth: MemberNotificationHealth.ok,
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        const TeamScreen(businessId: 'biz-1'),
        overrides: [
          teamRepositoryProvider.overrideWithValue(repo),
          configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSurface), findsWidgets);
    expect(find.byType(CounterlineIcon), findsWidgets);
    expect(find.byType(AppStatusBadge), findsWidgets);
    expect(find.byKey(const Key('member-owner-1')), findsOneWidget);
  });

  testWidgets('demo shell uses Counterline controls', (tester) async {
    final session = _demoSession(DemoRole.owner);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...buildDemoOverrides(session: session, onExit: () {}),
          demoSessionProvider.overrideWith((ref) {
            final controller = DemoSessionController();
            controller.enter(DemoRole.owner);
            return controller;
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const DemoShell(businessId: kDemoBusinessId, role: DemoRole.owner),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('demo-banner')), findsOneWidget);
    expect(find.byType(CounterlineIcon), findsWidgets);
    expect(find.byKey(const Key('demo-reset')), findsOneWidget);
    expect(
      tester.widget<AppPillButton>(find.byKey(const Key('demo-reset'))).label,
      AppLocalizations.of(tester.element(find.byKey(const Key('demo-banner'))))!.demoReset,
    );
  });

  testWidgets('demo site preview uses Counterline surfaces and controls', (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: SingleChildScrollView(
            child: DemoSitePreview(
              profile: BusinessProfile(
                name: 'Demo Shop',
                category: 'Kopi',
                description: 'Deskripsi',
                contact: ContactOptions(webChat: true, requestCallback: true),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('demo-site-preview')), findsOneWidget);
    expect(find.byType(AppSurface), findsWidgets);
    expect(find.byType(CounterlineIcon), findsWidgets);
    expect(find.byType(AppStatusBadge), findsWidgets);
    expect(find.byKey(const Key('preview-footer')), findsOneWidget);
  });
}
