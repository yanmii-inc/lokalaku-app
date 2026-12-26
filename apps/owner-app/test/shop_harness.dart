// Shared harness for the Shop & Account widget tests: seeds a realistic
// Counterline business profile, three-person roster and account profile.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/account_repository.dart';
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/data/chat_models.dart';
import 'package:lokalaku/data/chat_repository.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/data/notification_repository.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/data/profile_models.dart';
import 'package:lokalaku/data/profile_repository.dart';
import 'package:lokalaku/data/settings_repository.dart';
import 'package:lokalaku/data/team_models.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/services/invite_sharer.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';

import 'fakes.dart';

class FixedLocaleController extends LocaleController {
  FixedLocaleController(this.locale);

  final Locale locale;

  @override
  Future<Locale?> build() async => locale;
}

class HarnessSettingsRepository implements SettingsRepository {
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

BusinessProfile sampleShopProfile() {
  return const BusinessProfile(
    name: 'Cedar Street Optical',
    category: 'Optical Studio',
    description:
        'Neighborhood optical studio for same-day frame repairs, lens pickups, and custom fittings.',
    address: '418 Cedar Street, Suite B, Portland, OR 97205',
    lat: 45.5231,
    lng: -122.6765,
    hours: [OpeningHour(day: 1, open: '09:00', close: '18:00')],
    whatsapp: '+1 (503) 555-0148',
    contactPhone: '+1 (503) 555-0148',
    email: 'hello@cedaroptical.com',
    instagram: 'instagram.com/cedaroptical',
    xThreads: '@cedaroptical',
    websiteUrl: 'https://cedaroptical.com',
  );
}

List<TeamMember> sampleRoster({DateTime? now}) {
  final at = now ?? DateTime.utc(2026, 12, 1);
  return [
    TeamMember(
      userId: 'user-owner',
      displayName: 'Sam Rivera',
      role: 'owner',
      onDuty: true,
      joinedAt: at.subtract(const Duration(days: 90)),
    ),
    TeamMember(
      userId: 'user-maya',
      displayName: 'Maya Lin',
      role: 'staff',
      onDuty: true,
      joinedAt: at.subtract(const Duration(days: 45)),
    ),
    TeamMember(
      userId: 'user-alex',
      displayName: 'Alex Torres',
      role: 'staff',
      onDuty: false,
      joinedAt: at.subtract(const Duration(days: 10)),
    ),
  ];
}

class ShopHarness {
  ShopHarness({
    required this.profile,
    required this.team,
    required this.account,
    required this.gateway,
    required this.photos,
    required this.sharer,
    required this.container,
  });

  final FakeProfileRepository profile;
  final FakeTeamRepository team;
  final FakeAccountRepository account;
  final FakeGateway gateway;
  final FakePhotoRepository photos;
  final FakeInviteSharer sharer;
  final ProviderContainer container;
}

Future<ShopHarness> pumpShop(
  WidgetTester tester, {
  String role = 'owner',
  String currentUserId = 'user-owner',
  Size size = const Size(390, 844),
  double textScale = 1.0,
  Locale locale = const Locale('en'),
  FakeProfileRepository? profileRepository,
  FakeTeamRepository? teamRepository,
  FakeAccountRepository? accountRepository,
  FakeGateway? gateway,
  FakePhotoRepository? photoRepository,
  FakeInviteSharer? sharer,
  String assetsBaseUrl = 'https://assets.test',
  bool openShop = true,
  List<Override> extraOverrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final profile = profileRepository ?? FakeProfileRepository(existing: sampleShopProfile());
  final team = teamRepository ?? FakeTeamRepository(existingMembers: sampleRoster());
  final account = accountRepository ?? FakeAccountRepository();
  final gatewayF = gateway ?? FakeGateway();
  final photos = photoRepository ?? FakePhotoRepository();
  final sharerF = sharer ?? FakeInviteSharer();

  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(
        gateway: gatewayF,
        loader: (_) async => [BusinessMembership(businessId: 'biz-1', role: role)],
      ),
      localeProvider.overrideWith(() => FixedLocaleController(locale)),
      storageProvider.overrideWith((ref) async => FakeStorage()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
      callbackRepositoryProvider.overrideWithValue(FakeCallbackRepository()),
      notificationRepositoryProvider.overrideWith((ref) => FakeNotificationRepository()),
      teamRepositoryProvider.overrideWithValue(team),
      profileRepositoryProvider.overrideWithValue(profile),
      accountRepositoryProvider.overrideWithValue(account),
      photoRepositoryProvider.overrideWithValue(photos),
      assetBaseUrlProvider.overrideWithValue(assetsBaseUrl),
      inviteSharerProvider.overrideWithValue(sharerF),
      currentUserIdProvider.overrideWithValue(currentUserId),
      onDutyServiceMonitorProvider.overrideWithValue(FakeOnDutyServiceMonitor()),
      settingsRepositoryProvider.overrideWithValue(HarnessSettingsRepository()),
      ...extraOverrides,
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: HomeScreen(
          active: BusinessMembership(businessId: 'biz-1', role: role),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  if (openShop) {
    final shopNav = size.width >= 840
        ? find.byKey(const Key('rail-nav-shop'))
        : find.byKey(const Key('shell-nav-shop'));
    await tester.tap(shopNav);
    await tester.pumpAndSettle();
  }

  return ShopHarness(
    profile: profile,
    team: team,
    account: account,
    gateway: gatewayF,
    photos: photos,
    sharer: sharerF,
    container: container,
  );
}

Finder shopScrollable(String scrollKey) =>
    find.descendant(of: find.byKey(Key(scrollKey)), matching: find.byType(Scrollable)).first;

Future<void> scrollShopTo(
  WidgetTester tester,
  Finder target, {
  String scrollKey = 'shop-presence-scroll',
  double delta = 260,
}) async {
  await tester.scrollUntilVisible(target, delta, scrollable: shopScrollable(scrollKey));
  // Keep the target centered so the auto-collapsing hero shifting content up
  // does not leave it scrolled past the top edge.
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pumpAndSettle();
}
