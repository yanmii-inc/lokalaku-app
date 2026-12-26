// Shop Presence (Figma frames 36:3 mobile, 36:240 desktop): profile fields,
// save persistence, map pin & photo entry points, role gating and legacy
// tools access.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/photo_models.dart';
import 'package:lokalaku/data/publish_repository.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/brand_image_screens.dart';
import 'package:lokalaku/screens/map_pin_picker.dart';
import 'package:lokalaku/screens/photos_screen.dart';

import 'fakes.dart';
import 'shop_harness.dart';

void main() {
  test('shop assets are bundled', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final hero = await rootBundle.load('assets/shop/hero.jpg');
    final map = await rootBundle.load('assets/shop/map.jpg');
    expect(hero.lengthInBytes, greaterThan(0));
    expect(map.lengthInBytes, greaterThan(0));
  });

  testWidgets('mobile Presence renders the Figma fields and saves edits', (tester) async {
    final h = await pumpShop(tester);

    expect(find.byKey(const Key('shop-brand-card')), findsOneWidget);
    expect(find.byKey(const Key('shop-change-hero')), findsOneWidget);
    expect(find.byKey(const Key('shop-change-logo')), findsOneWidget);
    final logoRect = tester.getRect(find.byKey(const Key('shop-logo')));
    final logoEditRect = tester.getRect(find.byKey(const Key('shop-change-logo')));
    expect(logoEditRect.center.dx, greaterThan(logoRect.center.dx));
    expect(logoEditRect.center.dy, greaterThan(logoRect.center.dy));
    expect(find.byKey(const Key('shop-description-field')), findsOneWidget);
    expect(find.byKey(const Key('shop-address-card')), findsOneWidget);
    expect(find.byKey(const Key('shop-website-field')), findsNothing);
    expect(find.text('Partner'), findsWidgets);
    expect(find.text('cedarstreetoptical.counterline.app'), findsOneWidget);
    expect(find.byKey(const Key('shop-save-presence')), findsOneWidget);

    TextField field(String key) => tester.widget<TextField>(find.byKey(Key(key)));
    expect(field('shop-description-field').controller!.text, contains('Neighborhood optical'));
    await tester.enterText(find.byKey(const Key('shop-description-field')), 'Updated description');

    await scrollShopTo(tester, find.byKey(const Key('shop-adjust-pin')));
    expect(find.text('45.5231° N, 122.6765° W'), findsOneWidget);
    await scrollShopTo(tester, find.byKey(const Key('shop-contact-card')));
    expect(find.byKey(const Key('shop-contact-card')), findsOneWidget);
    expect(find.byKey(const Key('shop-website-field')), findsNothing);
    expect(field('shop-email-field').controller!.text, 'hello@cedaroptical.com');
    expect(field('shop-email-field').enabled, isFalse);
    expect(field('shop-email-field').readOnly, isTrue);
    expect(field('shop-phone-field').controller!.text, '+1 (503) 555-0148');
    expect(field('shop-instagram-field').controller!.text, 'instagram.com/cedaroptical');
    expect(field('shop-x-field').controller!.text, '@cedaroptical');

    await scrollShopTo(tester, find.byKey(const Key('shop-phone-field')));
    await tester.enterText(find.byKey(const Key('shop-phone-field')), '+1 (503) 555-0199');
    await tester.enterText(find.byKey(const Key('shop-instagram-field')), 'instagram.com/news');
    await tester.tap(find.byKey(const Key('shop-save-presence')));
    await tester.pumpAndSettle();

    expect(h.profile.saved, hasLength(1));
    final saved = h.profile.saved.single;
    expect(saved.description, 'Updated description');
    expect(saved.contactPhone, '+1 (503) 555-0199');
    expect(saved.whatsapp, '+1 (503) 555-0199');
    expect(saved.instagram, 'instagram.com/news');
    expect(saved.lat, 45.5231);
    expect(saved.lng, -122.6765);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('mobile Presence save failure shows localized error', (tester) async {
    final profile = FakeProfileRepository(
      existing: sampleShopProfile(),
      saveError: Exception('offline'),
    );
    await pumpShop(tester, profileRepository: profile);

    await tester.enterText(find.byKey(const Key('shop-description-field')), 'Will fail');
    await tester.tap(find.byKey(const Key('shop-save-presence')));
    await tester.pumpAndSettle();

    expect(profile.saved, isEmpty);
    expect(find.text('Could not save partner profile. Try again.'), findsOneWidget);
  });

  testWidgets('profile load error keeps legacy tools reachable', (tester) async {
    final profile = FakeProfileRepository();
    await pumpShop(tester, profileRepository: profile);

    expect(find.byKey(const Key('shop-presence-error')), findsOneWidget);
    expect(find.text('Could not load partner profile.'), findsOneWidget);
    expect(find.byKey(const Key('home-health')), findsOneWidget);
    expect(find.byKey(const Key('home-team')), findsOneWidget);
    profile.existing = sampleShopProfile();
    await tester.tap(find.byKey(const Key('shop-presence-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-description-field')), findsOneWidget);
  });

  testWidgets('Change Hero and Change Logo open focused brand flows', (tester) async {
    await pumpShop(tester);

    await tester.tap(find.byKey(const Key('shop-change-hero')));
    await tester.pumpAndSettle();
    expect(find.byType(BrandHeroScreen), findsOneWidget);
    expect(find.byType(PhotosScreen), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-change-logo')));
    await tester.pumpAndSettle();
    expect(find.byType(BrandLogoScreen), findsOneWidget);
    expect(find.byType(PhotosScreen), findsNothing);
  });

  testWidgets('brand card renders processed hero and logo from photos', (tester) async {
    final repo = FakePhotoRepository(
      existing: [
        const Photo(
          id: 'logo-1',
          storageKey: 'biz-1/logo-1/original',
          sort: 0,
          isHero: false,
          isLogo: true,
          variants: {'480': 'biz-1/logo-1/480.webp'},
        ),
        const Photo(
          id: 'p-1',
          storageKey: 'biz-1/p-1/original',
          sort: 1,
          isHero: false,
          variants: {'800': 'biz-1/p-1/800.webp'},
        ),
        const Photo(
          id: 'p-2',
          storageKey: 'biz-1/p-2/original',
          sort: 2,
          isHero: true,
          variants: {'800': 'biz-1/p-2/800.webp'},
        ),
      ],
    );
    await pumpShop(tester, photoRepository: repo);

    final hero = tester.widget<Image>(find.byKey(const Key('shop-hero-image')));
    expect((hero.image as NetworkImage).url, 'https://assets.test/assets/biz-1/p-2/800.webp');
    final logo = tester.widget<Image>(find.byKey(const Key('shop-logo-image')));
    expect((logo.image as NetworkImage).url, 'https://assets.test/assets/biz-1/logo-1/480.webp');
  });

  testWidgets('brand card uses first gallery photo and falls back when pending', (tester) async {
    final repo = FakePhotoRepository(
      existing: [
        const Photo(
          id: 'logo-pending',
          storageKey: 'biz-1/logo-pending/original',
          sort: 0,
          isHero: false,
          isLogo: true,
        ),
        const Photo(
          id: 'p-1',
          storageKey: 'biz-1/p-1/original',
          sort: 1,
          isHero: false,
          variants: {'800': 'biz-1/p-1/800.webp'},
        ),
      ],
    );
    await pumpShop(tester, photoRepository: repo);

    // First non-logo gallery photo becomes the hero when no is_hero row is set.
    final hero = tester.widget<Image>(find.byKey(const Key('shop-hero-image')));
    expect((hero.image as NetworkImage).url, 'https://assets.test/assets/biz-1/p-1/800.webp');
    // Processing logo keeps the icon fallback until variants arrive.
    expect(find.byKey(const Key('shop-logo-fallback')), findsOneWidget);
    expect(find.byKey(const Key('shop-logo-image')), findsNothing);

    // Worker finishes between polls; the card refreshes and stops polling.
    repo.existing = [
      const Photo(
        id: 'logo-pending',
        storageKey: 'biz-1/logo-pending/original',
        sort: 0,
        isHero: false,
        isLogo: true,
        variants: {'480': 'biz-1/logo-pending/480.webp'},
      ),
      const Photo(
        id: 'p-1',
        storageKey: 'biz-1/p-1/original',
        sort: 1,
        isHero: false,
        variants: {'800': 'biz-1/p-1/800.webp'},
      ),
    ];
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-logo-image')), findsOneWidget);
    final callsAfterProcessed = repo.listCalls;
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(repo.listCalls, callsAfterProcessed);
  });

  testWidgets('brand card falls back to bundled hero with no photos', (tester) async {
    await pumpShop(tester);
    expect(find.byKey(const Key('shop-hero-fallback')), findsOneWidget);
    expect(find.byKey(const Key('shop-logo-fallback')), findsOneWidget);
    expect(find.byKey(const Key('shop-hero-image')), findsNothing);
    expect(find.byKey(const Key('shop-logo-image')), findsNothing);
  });

  testWidgets('Adjust Pin opens the map pin picker', (tester) async {
    await pumpShop(tester);
    await scrollShopTo(tester, find.byKey(const Key('shop-adjust-pin')));
    await tester.tap(find.byKey(const Key('shop-adjust-pin')));
    await tester.pumpAndSettle();
    expect(find.byType(MapPinPickerScreen), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);

    // Returning a picked pin updates the displayed coordinates and saved row.
    Navigator.of(
      tester.element(find.byType(MapPinPickerScreen)),
    ).pop(const MapPinResult(-6.3, 106.9));
    await tester.pumpAndSettle();
    expect(find.text('6.3000° S, 106.9000° E'), findsOneWidget);
  });

  testWidgets('desktop Presence shows two-column cards and saves Website URL', (tester) async {
    final h = await pumpShop(tester, size: const Size(1280, 1024));

    expect(find.text('Partner & Website Presence'), findsOneWidget);
    expect(find.text('Public profile, location, and contact links'), findsOneWidget);
    final logoRect = tester.getRect(find.byKey(const Key('shop-logo')));
    final nameRect = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('shop-brand-card')),
        matching: find.text('Cedar Street Optical'),
      ),
    );
    expect(nameRect.top, lessThan(logoRect.bottom));
    expect(find.byKey(const Key('shop-desktop-tab-presence')), findsOneWidget);
    expect(find.byKey(const Key('shop-desktop-tab-account')), findsOneWidget);
    expect(find.byKey(const Key('shop-staff-summary-card')), findsOneWidget);
    expect(find.byKey(const Key('shop-add-staff')), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.byKey(const Key('shop-address-map-location')), findsNothing);
    expect(find.text('Address & Map Location'), findsOneWidget);
    expect(find.byKey(const Key('shop-website-field')), findsOneWidget);
    expect(find.text('45.5231° N, 122.6765° W'), findsOneWidget);
    expect(find.text('3 team members on counter duty'), findsOneWidget);
    expect(find.text('Sam Rivera'), findsOneWidget);
    expect(find.text('Maya Lin'), findsOneWidget);
    expect(find.text('Alex Torres'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('shop-website-field')), 'https://new.example.com');
    await tester.enterText(find.byKey(const Key('shop-description-field')), 'Desktop edit');
    await tester.tap(find.byKey(const Key('shop-save-presence')));
    await tester.pumpAndSettle();

    expect(h.profile.saved, hasLength(1));
    expect(h.profile.saved.single.websiteUrl, 'https://new.example.com');
    expect(h.profile.saved.single.description, 'Desktop edit');
    expect(tester.takeException(), isNull);
  });

  testWidgets('hero auto-collapses with parallax while scrolling and restores at top', (
    tester,
  ) async {
    await pumpShop(tester);

    double viewportHeight() => tester.getSize(find.byKey(const Key('shop-hero-viewport'))).height;
    double heroImageTop() => tester.getTopLeft(find.byKey(const Key('shop-hero-fallback'))).dy;
    double heroImageHeight() => tester.getSize(find.byKey(const Key('shop-hero-fallback'))).height;

    expect(viewportHeight(), 190);
    final expandedTop = heroImageTop();
    final expandedImageHeight = heroImageHeight();

    final scrollable = tester.state<ScrollableState>(shopScrollable('shop-presence-scroll'));
    scrollable.position.jumpTo(74);
    await tester.pump();
    final midHeight = viewportHeight();
    expect(midHeight, lessThan(190));
    expect(midHeight, greaterThan(72));
    expect(heroImageTop(), lessThan(expandedTop));
    expect(heroImageHeight(), expandedImageHeight);

    scrollable.position.jumpTo(200);
    await tester.pump();
    expect(viewportHeight(), 72);
    final collapsedTop = heroImageTop();
    expect(collapsedTop, lessThan(expandedTop));
    expect(heroImageHeight(), expandedImageHeight);

    scrollable.position.jumpTo(0);
    await tester.pump();
    expect(viewportHeight(), 190);
    expect(heroImageTop(), expandedTop);
  });

  testWidgets('desktop hero collapses to a shorter strip and tracks scroll parallax', (
    tester,
  ) async {
    await pumpShop(tester, size: const Size(1280, 1024));

    double viewportHeight() => tester.getSize(find.byKey(const Key('shop-hero-viewport'))).height;
    double heroImageTop() => tester.getTopLeft(find.byKey(const Key('shop-hero-fallback'))).dy;
    double logoTop() => tester.getTopLeft(find.byKey(const Key('shop-logo'))).dy;

    expect(viewportHeight(), 220);
    final expandedTop = heroImageTop();
    final expandedLogoTop = logoTop();

    final scrollable = tester.state<ScrollableState>(shopScrollable('shop-presence-scroll'));
    scrollable.position.jumpTo(300);
    await tester.pumpAndSettle();

    expect(viewportHeight(), 84);
    expect(heroImageTop(), lessThan(expandedTop));
    expect(logoTop(), lessThan(expandedLogoTop));
    // The owner control stays reachable inside the collapsed strip.
    expect(find.byKey(const Key('shop-change-hero')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop header toggles to Account and Shop Presence returns', (tester) async {
    await pumpShop(tester, size: const Size(1280, 1024));

    await tester.tap(find.byKey(const Key('shop-desktop-tab-account')));
    await tester.pumpAndSettle();
    expect(find.text('Account Settings'), findsOneWidget);
    expect(find.byKey(const Key('shop-profile-card')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shop-back-to-presence')));
    await tester.pumpAndSettle();
    expect(find.text('Partner & Website Presence'), findsOneWidget);
    expect(find.byKey(const Key('shop-brand-card')), findsOneWidget);
  });

  testWidgets('desktop rail avatar opens Account Settings', (tester) async {
    await pumpShop(tester, size: const Size(1280, 1024));
    expect(find.byKey(const Key('rail-account-avatar')), findsOneWidget);
    final box = tester.getSize(find.byKey(const Key('rail-account-avatar')));
    expect(box.width, greaterThanOrEqualTo(48));
    expect(box.height, greaterThanOrEqualTo(48));

    await tester.tap(find.byKey(const Key('rail-account-avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Account Settings'), findsOneWidget);
    expect(find.byKey(const Key('shop-profile-card')), findsOneWidget);
  });

  testWidgets('staff sees read-only Presence without owner controls', (tester) async {
    await pumpShop(tester, role: 'staff', currentUserId: 'user-maya');

    expect(find.byKey(const Key('shop-save-presence')), findsNothing);
    expect(find.byKey(const Key('shop-change-hero')), findsNothing);
    expect(find.byKey(const Key('shop-change-logo')), findsNothing);
    final description = tester.widget<TextField>(find.byKey(const Key('shop-description-field')));
    expect(description.readOnly, isTrue);
    final address = tester.widget<TextField>(find.byKey(const Key('shop-address-field')));
    expect(address.readOnly, isTrue);
    await scrollShopTo(tester, find.byKey(const Key('shop-adjust-pin')));
    final adjust = tester.widget<TextButton>(find.byKey(const Key('shop-adjust-pin')));
    expect(adjust.onPressed, isNull);
    await scrollShopTo(tester, find.byKey(const Key('shop-phone-field')));
    final phone = tester.widget<TextField>(find.byKey(const Key('shop-phone-field')));
    expect(phone.readOnly, isTrue);

    await scrollShopTo(tester, find.byKey(const Key('home-leave')));
    expect(find.byKey(const Key('home-leave')), findsOneWidget);
    expect(find.byKey(const Key('home-edit-profile')), findsNothing);
    expect(find.byKey(const Key('home-settings')), findsNothing);
  });

  testWidgets('owner tools card preserves legacy entries and 48dp targets', (tester) async {
    await pumpShop(tester);

    final saveBox = tester.getSize(find.byKey(const Key('shop-save-presence')));
    expect(saveBox.width, greaterThanOrEqualTo(48));
    expect(saveBox.height, greaterThanOrEqualTo(48));
    final avatarBox = tester.getSize(find.byKey(const Key('shop-account-avatar')));
    expect(avatarBox.width, greaterThanOrEqualTo(48));
    expect(avatarBox.height, greaterThanOrEqualTo(48));

    await scrollShopTo(tester, find.byKey(const Key('home-publish')));
    expect(find.byKey(const Key('home-health')), findsOneWidget);
    expect(find.byKey(const Key('home-edit-profile')), findsOneWidget);
    expect(find.byKey(const Key('home-photos')), findsOneWidget);
    expect(find.byKey(const Key('home-generate')), findsOneWidget);
    expect(find.byKey(const Key('home-publish')), findsOneWidget);
    await scrollShopTo(tester, find.byKey(const Key('home-settings')));
    expect(find.byKey(const Key('home-team')), findsOneWidget);
    expect(find.byKey(const Key('home-insights')), findsOneWidget);
    expect(find.byKey(const Key('home-settings')), findsOneWidget);
    expect(find.byKey(const Key('language-menu-btn')), findsOneWidget);
  });

  testWidgets('Indonesian locale localizes Presence copy', (tester) async {
    await pumpShop(tester, locale: const Locale('id'));
    expect(find.text('Simpan'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Staf'), findsOneWidget);
    expect(find.text('Deskripsi Singkat'), findsOneWidget);
    expect(find.text('Alamat & Lokasi'), findsOneWidget);
    await scrollShopTo(tester, find.byKey(const Key('shop-contact-card')));
    expect(find.text('Kontak & Tautan Sosial'), findsOneWidget);
  });

  testWidgets('1.3x text scale mobile Presence does not overflow', (tester) async {
    await pumpShop(tester, textScale: 1.3);
    await scrollShopTo(tester, find.byKey(const Key('home-settings')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty business email pre-fills with logged-in email and is disabled', (
    tester,
  ) async {
    final profile = FakeProfileRepository(existing: sampleShopProfile().copyWith(email: ''));
    await pumpShop(tester, profileRepository: profile);

    await scrollShopTo(tester, find.byKey(const Key('shop-email-field')));
    final emailField = tester.widget<TextField>(find.byKey(const Key('shop-email-field')));
    expect(emailField.controller!.text, 'sam@cedaroptical.com');
    expect(emailField.enabled, isFalse);
    expect(emailField.readOnly, isTrue);
  });

  testWidgets('View button opens environment site URL after saving published profile', (
    tester,
  ) async {
    final launched = <String>[];
    final profile = FakeProfileRepository(
      existing: sampleShopProfile().copyWith(slug: 'cedar-optical'),
    );
    final publishRepo = _FakePublishRepository(
      SiteState(
        version: 2,
        buildStatus: 'done',
        publishedAt: DateTime.utc(2026, 12, 21),
        url: null,
      ),
    );
    await pumpShop(
      tester,
      profileRepository: profile,
      extraOverrides: [
        configProvider.overrideWith(
          (ref) async => const AppConfig(
            endpoints: AppEndpoints(siteBase: 'https://lokalaku.id/sites'),
            featureFlags: {},
          ),
        ),
        publishRepositoryProvider.overrideWithValue(publishRepo),
        siteUrlLauncherProvider.overrideWithValue((url) async {
          launched.add(url);
          return true;
        }),
      ],
    );

    await tester.tap(find.byKey(const Key('shop-save-presence')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-view-site')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shop-view-site')));
    await tester.pump();
    expect(launched, ['https://lokalaku.id/sites/cedar-optical']);
  });
}

class _FakePublishRepository implements PublishRepository {
  _FakePublishRepository(this._site);

  final SiteState? _site;

  @override
  Future<SiteState?> load(String businessId) async => _site;

  @override
  Future<void> publish(String businessId) async {}

  @override
  Future<void> unpublish(String businessId) async {}
}
