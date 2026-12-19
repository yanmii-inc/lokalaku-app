// Home hub navigation (batch follow-up to TASK-MOB-005/006/009): the owner
// must be able to reach generation, publish, insights and settings from the
// home screen. Tapping an entry pushes the matching screen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/app.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/features/insights/insights_screen.dart';
import 'package:lokalaku/features/publish/publish_screen.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/data/insights_repository.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/data/publish_repository.dart';
import 'package:lokalaku/data/site_content_models.dart';
import 'package:lokalaku/data/site_content_repository.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'fakes.dart';

class _FixedLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('id');
}

class _FakeInsightsRepository implements InsightsRepository {
  const _FakeInsightsRepository();

  @override
  Future<WeeklyInsights> load(String businessId) async => const WeeklyInsights(
    pageViews: 0,
    chatsOpened: 0,
    visitorMessages: 0,
    leadsCaptured: 0,
    unanswered: 0,
    avgFirstReplySeconds: 0,
  );
}

class _FakePublishRepository implements PublishRepository {
  @override
  Future<SiteState?> load(String businessId) async => null;

  @override
  Future<void> publish(String businessId) async {}

  @override
  Future<void> unpublish(businessId) async {}
}

class _FakeSiteContentRepository implements SiteContentRepository {
  @override
  Future<SiteContent> generate(String businessId, {bool force = false}) async =>
      throw UnimplementedError();

  @override
  Future<SiteContent?> load(String businessId) async => null;

  @override
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent c) async => 1;
}

Future<void> _pumpHome(WidgetTester tester) async {
  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(
        gateway: FakeGateway(),
        loader: (String userId) async => const [
          BusinessMembership(businessId: 'biz-1', role: 'owner'),
        ],
      ),
      localeProvider.overrideWith(() => _FixedLocaleController()),
      storageProvider.overrideWith((ref) async => FakeStorage()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
      notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
      photoRepositoryProvider.overrideWithValue(FakePhotoRepository()),
      insightsRepositoryProvider.overrideWithValue(const _FakeInsightsRepository()),
      publishRepositoryProvider.overrideWithValue(_FakePublishRepository()),
      siteContentRepositoryProvider.overrideWithValue(_FakeSiteContentRepository()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomeScreen(
          active: BusinessMembership(businessId: 'biz-1', role: 'owner'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home shows the five core-loop entries', (tester) async {
    await _pumpHome(tester);

    expect(find.byKey(const Key('shell-nav-chats')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home-edit-profile')), findsOneWidget);
    expect(find.byKey(const Key('home-generate')), findsOneWidget);
    expect(find.byKey(const Key('home-publish')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('home-insights')), 120);
    expect(find.byKey(const Key('home-insights')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('home-settings')), 120);
    expect(find.byKey(const Key('home-settings')), findsOneWidget);
  });

  testWidgets('tapping publish pushes the publish screen', (tester) async {
    await _pumpHome(tester);

    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('home-publish')), 200);
    await tester.ensureVisible(find.byKey(const Key('home-publish')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-publish')));
    await tester.pump(); // start navigation
    await tester.pump(const Duration(milliseconds: 300)); // route animation
    await tester.pumpAndSettle();
    // Publish screen with no site row: title in the app bar proves the push.
    expect(find.byType(PublishScreen), findsOneWidget);
  });

  testWidgets('tapping insights pushes the insights screen', (tester) async {
    await _pumpHome(tester);

    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('home-insights')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-insights')));
    await tester.pump(); // start navigation
    await tester.pump(const Duration(milliseconds: 300)); // route animation
    await tester.pumpAndSettle();
    expect(find.byType(InsightsScreen), findsOneWidget);
  });
}
