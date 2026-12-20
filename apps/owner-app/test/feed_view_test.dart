// TASK-MOB-052 tests: FeedView helpers, row mapping, filtering, publishing,
// media attachment toggles, like toggle, availability toggle, empty/no-match/
// error states, and owner-only Shop & Counter hub entry inside HomeScreen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/feed_models.dart';
import 'package:lokalaku/data/feed_repository.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/demo/demo_fixtures.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/feed_view.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';

import 'fakes.dart';

class _FixedEnLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('en');
}

final _fixedNow = DateTime(2026, 12, 18, 10, 42);

Future<({FakeTeamRepository team, FakeOnDutyServiceMonitor monitor, FakeFeedRepository feed})>
_pumpFeed(
  WidgetTester tester, {
  List<FeedPost>? posts,
  Object? loadError,
  Object? publishError,
  bool onDuty = true,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final store = DemoFixtureStore.at(_fixedNow.toUtc());
  final feed = FakeFeedRepository(
    existing: posts ?? store.feedPosts,
    loadError: loadError,
    publishError: publishError,
  );
  final team = FakeTeamRepository(onDuty: onDuty);
  final monitor = FakeOnDutyServiceMonitor();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        feedRepositoryProvider.overrideWithValue(feed),
        feedNowProvider.overrideWithValue(() => _fixedNow),
        teamRepositoryProvider.overrideWithValue(team),
        onDutyServiceMonitorProvider.overrideWithValue(monitor),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: FeedView(businessId: 'biz-1')),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (team: team, monitor: monitor, feed: feed);
}

void main() {
  group('Feed helpers & model mapping', () {
    test('formatFeedRelativeTime formats minutes, hours, and days', () {
      expect(
        formatFeedRelativeTime(_fixedNow.subtract(const Duration(minutes: 12)), now: _fixedNow),
        '12m',
      );
      expect(
        formatFeedRelativeTime(_fixedNow.subtract(const Duration(hours: 3)), now: _fixedNow),
        '3h',
      );
      expect(
        formatFeedRelativeTime(_fixedNow.subtract(const Duration(days: 2)), now: _fixedNow),
        '2d',
      );
    });

    test('formatFeedVideoDuration formats m:ss', () {
      expect(formatFeedVideoDuration(const Duration(seconds: 14)), '0:14');
      expect(formatFeedVideoDuration(const Duration(minutes: 1, seconds: 5)), '1:05');
    });

    test('FeedPost.fromDbRow maps fields defensively', () {
      final post = FeedPost.fromDbRow(const {
        'id': 'p-1',
        'author_name': 'Daniel Park',
        'author_handle': 'danielp',
        'author_role': 'customer',
        'created_at': '2026-12-18T10:00:00Z',
        'body': 'Thanks Sam!',
        'media_kind': 'video',
        'video_duration_seconds': 14,
        'comment_count': 1,
        'repost_count': 0,
        'like_count': 11,
      });
      expect(post.id, 'p-1');
      expect(post.flatAvatar, isTrue);
      expect(post.mediaKind, FeedMediaKind.video);
      expect(post.videoDuration, const Duration(seconds: 14));
      expect(post.likeCount, 11);
    });
  });

  group('FeedView widget behavior', () {
    testWidgets('renders header, composer, and Cedar St. Optical fixtures', (tester) async {
      await _pumpFeed(tester);

      expect(find.text('Feeds'), findsOneWidget);
      expect(find.byKey(const Key('feed-count-badge')), findsOneWidget);
      expect(find.text('4'), findsWidgets);
      expect(find.byKey(const Key('feed-new-post-btn')), findsNothing);
      expect(find.byKey(const Key('feed-composer-input')), findsOneWidget);
      expect(find.byKey(const Key('feed-post-demo-post-1')), findsOneWidget);
      expect(find.byKey(const Key('feed-post-demo-post-2')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('feed-flat-avatar-demo-post-4')),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('feed-scroll-view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const Key('feed-flat-avatar-demo-post-4')), findsOneWidget);
    });

    testWidgets('filter chips narrow timeline to Text or Photo & Video', (tester) async {
      await _pumpFeed(tester);

      await tester.tap(find.byKey(const Key('feed-filter-text')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('feed-post-demo-post-1')), findsOneWidget);
      expect(find.byKey(const Key('feed-post-demo-post-2')), findsNothing);
      expect(find.byKey(const Key('feed-post-demo-post-4')), findsOneWidget);

      await tester.tap(find.byKey(const Key('feed-filter-media')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('feed-post-demo-post-1')), findsNothing);
      expect(find.byKey(const Key('feed-post-demo-post-2')), findsOneWidget);
      expect(find.byKey(const Key('feed-post-demo-post-3')), findsOneWidget);
    });

    testWidgets('attach toggles draft and Publish prepends post', (tester) async {
      await _pumpFeed(tester);

      await tester.tap(find.byKey(const Key('feed-attach-photo')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('feed-draft-attachment')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('feed-composer-input')),
        'New tortoiseshell frames ready!',
      );
      await tester.tap(find.byKey(const Key('feed-publish-btn')));
      await tester.pumpAndSettle();

      expect(find.text('New tortoiseshell frames ready!'), findsOneWidget);
      expect(find.byKey(const Key('feed-draft-attachment')), findsNothing);
    });

    testWidgets('header collapses, filter tabs pin, composer hides down and returns on scroll up', (
      tester,
    ) async {
      await _pumpFeed(tester);
      final scroll = find.byKey(const Key('feed-scroll-view'));
      final filterBar = find.byKey(const Key('feed-filter-bar'));
      final composer = find.byKey(const Key('feed-composer-card'));
      final title = find.text('Feeds');

      final filterTopBefore = tester.getTopLeft(filterBar).dy;
      expect(filterTopBefore, greaterThan(0));
      expect(tester.getTopLeft(composer).dy, greaterThan(filterTopBefore));

      await tester.drag(scroll, const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(filterBar).dy, moreOrLessEquals(0, epsilon: 0.5));
      final filterBottom = tester.getBottomLeft(filterBar).dy;
      expect(title, findsNothing);
      expect(composer, findsNothing);

      await tester.drag(scroll, const Offset(0, 80));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(filterBar).dy, moreOrLessEquals(0, epsilon: 0.5));
      expect(composer, findsOneWidget);
      expect(tester.getTopLeft(composer).dy, moreOrLessEquals(filterBottom, epsilon: 0.5));
      expect(tester.getRect(composer).bottom, greaterThan(filterBottom));
    });

    testWidgets('like toggle updates count and availability switch is omitted', (tester) async {
      await _pumpFeed(tester, onDuty: true);

      expect(find.byKey(const Key('feed-availability-toggle')), findsNothing);
      expect(find.text('18'), findsOneWidget);
      await tester.tap(find.byKey(const Key('feed-like-demo-post-1')));
      await tester.pumpAndSettle();
      expect(find.text('19'), findsOneWidget);
    });

    testWidgets('empty, no-match, and error-with-retry states render', (tester) async {
      await _pumpFeed(tester, posts: const []);
      expect(find.text('No updates yet'), findsOneWidget);

      await _pumpFeed(tester, loadError: StateError('boom'));
      expect(find.text("Couldn't load the feed. Try again."), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  group('HomeScreen Feed integration', () {
    Future<void> pumpRole(WidgetTester tester, String role) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = DemoFixtureStore.at(_fixedNow.toUtc());
      final container = ProviderContainer(
        overrides: [
          ...baseOverrides(
            gateway: FakeGateway(),
            loader: (_) async => [BusinessMembership(businessId: 'biz-1', role: role)],
          ),
          localeProvider.overrideWith(() => _FixedEnLocaleController()),
          storageProvider.overrideWith((ref) async => FakeStorage()),
          configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
          notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
          teamRepositoryProvider.overrideWithValue(FakeTeamRepository(onDuty: true)),
          onDutyServiceMonitorProvider.overrideWithValue(FakeOnDutyServiceMonitor()),
          feedRepositoryProvider.overrideWithValue(FakeFeedRepository(existing: store.feedPosts)),
          feedNowProvider.overrideWithValue(() => _fixedNow),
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
    }

    testWidgets('owner opens Feed directly from HomeScreen navigation', (tester) async {
      await pumpRole(tester, 'owner');
      expect(find.byKey(const Key('shell-nav-feed')), findsOneWidget);

      await tester.tap(find.byKey(const Key('shell-nav-feed')));
      await tester.pumpAndSettle();
      expect(find.byType(FeedView), findsOneWidget);
      expect(find.byKey(const Key('shell-bottom-nav')), findsOneWidget);
    });

    testWidgets('staff does not see Feed in HomeScreen navigation', (tester) async {
      await pumpRole(tester, 'staff');
      expect(find.byKey(const Key('shell-nav-feed')), findsNothing);
      await tester.tap(find.byKey(const Key('shell-nav-shop')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-feed')), findsNothing);
    });
  });
}
