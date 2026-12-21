// Widget tests for focused logo and hero flows (TASK-MOB-062 AC2-AC3).
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/photo_models.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/brand_image_screens.dart';

import 'fakes.dart';

Photo brandPhoto(
  String id, {
  int sort = 0,
  bool hero = false,
  bool logo = false,
  String? alt,
  Map<String, String> variants = const {},
}) => Photo(
  id: id,
  storageKey: 'biz-1/$id/original',
  sort: sort,
  isHero: hero,
  isLogo: logo,
  altText: alt,
  variants: variants,
);

Future<void> pumpLauncher(
  WidgetTester tester, {
  required Widget Function() screen,
  required FakePhotoRepository repo,
  FakePhotoPicker? picker,
  FakePhotoCompressor? compressor,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        photoRepositoryProvider.overrideWithValue(repo),
        if (picker != null) photoPickerProvider.overrideWithValue(picker),
        if (compressor != null) photoCompressorProvider.overrideWithValue(compressor),
        assetBaseUrlProvider.overrideWithValue('https://assets.test'),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const Key('open-brand-screen'),
                onPressed: () =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen())),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void uiTest(String description, WidgetTesterCallback callback) =>
    testWidgets(description, callback, semanticsEnabled: false);

void main() {
  uiTest('logo flow uploads one exclusive logo and returns to caller', (tester) async {
    final repo = FakePhotoRepository();
    final picker = FakePhotoPicker(galleryPath: '/tmp/logo.png');
    final compressor = FakePhotoCompressor(result: Uint8List.fromList(const [7, 8, 9]));
    await pumpLauncher(
      tester,
      screen: () => const BrandLogoScreen(businessId: 'biz-1'),
      repo: repo,
      picker: picker,
      compressor: compressor,
    );

    await tester.tap(find.byKey(const Key('open-brand-screen')));
    await tester.pumpAndSettle();
    expect(find.byType(BrandLogoScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('logo-pick-gallery')));
    await tester.pumpAndSettle();

    expect(picker.calls, ['gallery']);
    expect(compressor.calls, ['/tmp/logo.png']);
    expect(repo.begun, hasLength(1));
    expect(repo.begun.single.isLogo, isTrue);
    expect(repo.puts.single.bytes, Uint8List.fromList(const [7, 8, 9]));
    expect(find.byType(BrandLogoScreen), findsNothing);
    expect(find.byKey(const Key('open-brand-screen')), findsOneWidget);
  });

  uiTest('logo failure retries with a fresh ticket and never empty bytes', (tester) async {
    final repo = FakePhotoRepository()..putFailures = 1;
    final picker = FakePhotoPicker(cameraPath: '/tmp/logo-cam.png');
    final compressor = FakePhotoCompressor();
    await pumpLauncher(
      tester,
      screen: () => const BrandLogoScreen(businessId: 'biz-1'),
      repo: repo,
      picker: picker,
      compressor: compressor,
    );
    await tester.tap(find.byKey(const Key('open-brand-screen')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('logo-pick-camera')));
    await tester.pumpAndSettle();

    expect(find.text('Upload failed'), findsOneWidget);
    expect(repo.begun, hasLength(1));
    expect(repo.puts, isEmpty);

    await tester.tap(find.byKey(const Key('logo-upload-retry-0')));
    await tester.pumpAndSettle();

    expect(repo.cancels, ['photo-new-1']);
    expect(repo.begun, hasLength(2));
    expect(repo.begun.every((b) => b.isLogo), isTrue);
    expect(repo.puts, hasLength(1));
    expect(find.byType(BrandLogoScreen), findsNothing);
  });

  uiTest('logo cancel discards the failed slot and its dangling row', (tester) async {
    final repo = FakePhotoRepository()..putFailures = 1;
    final picker = FakePhotoPicker(galleryPath: '/tmp/logo.png');
    await pumpLauncher(
      tester,
      screen: () => const BrandLogoScreen(businessId: 'biz-1'),
      repo: repo,
      picker: picker,
      compressor: FakePhotoCompressor(),
    );
    await tester.tap(find.byKey(const Key('open-brand-screen')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logo-pick-gallery')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('logo-upload-cancel-0')));
    await tester.pumpAndSettle();

    expect(repo.cancels, ['photo-new-1']);
    expect(repo.puts, isEmpty);
    expect(find.text('Upload failed'), findsNothing);
    expect(find.byType(BrandLogoScreen), findsOneWidget);
  });

  uiTest('hero selector lists only gallery photos and sets the exclusive hero', (tester) async {
    final repo = FakePhotoRepository(
      existing: [
        brandPhoto('logo-1', sort: 0, logo: true, alt: 'Logo'),
        brandPhoto('p-1', sort: 1, alt: 'Depan', variants: const {'800': 'biz-1/p-1/800.webp'}),
        brandPhoto(
          'p-2',
          sort: 2,
          hero: true,
          alt: 'Dalam',
          variants: const {'800': 'biz-1/p-2/800.webp'},
        ),
      ],
    );
    await pumpLauncher(
      tester,
      screen: () => const BrandHeroScreen(businessId: 'biz-1'),
      repo: repo,
    );
    await tester.tap(find.byKey(const Key('open-brand-screen')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hero-option-logo-1')), findsNothing);
    expect(find.byKey(const Key('hero-option-p-1')), findsOneWidget);
    expect(find.byKey(const Key('hero-option-p-2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hero-option-p-1')));
    await tester.pumpAndSettle();

    expect(repo.heroCalls, ['p-1']);
    expect(repo.existing.singleWhere((p) => p.id == 'p-1').isHero, isTrue);
    expect(repo.existing.singleWhere((p) => p.id == 'p-2').isHero, isFalse);
    expect(find.byType(BrandHeroScreen), findsNothing);
  });

  uiTest('hero flow uploads a new gallery photo and returns to caller', (tester) async {
    final repo = FakePhotoRepository();
    final picker = FakePhotoPicker(cameraPath: '/tmp/hero.png');
    final compressor = FakePhotoCompressor(result: Uint8List.fromList(const [4, 5, 6]));
    await pumpLauncher(
      tester,
      screen: () => const BrandHeroScreen(businessId: 'biz-1'),
      repo: repo,
      picker: picker,
      compressor: compressor,
    );
    await tester.tap(find.byKey(const Key('open-brand-screen')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hero-empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hero-pick-camera')));
    await tester.pumpAndSettle();

    expect(picker.calls, ['camera']);
    expect(repo.begun.single.isLogo, isFalse);
    expect(repo.puts.single.bytes, Uint8List.fromList(const [4, 5, 6]));
    expect(repo.heroCalls, ['photo-new-1']);
    expect(repo.existing.single.isHero, isTrue);
    expect(find.byType(BrandHeroScreen), findsNothing);
  });

  uiTest('hero upload at the 12-photo cap surfaces the localized message', (tester) async {
    final repo = FakePhotoRepository()..capReached = true;
    await pumpLauncher(
      tester,
      screen: () => const BrandHeroScreen(businessId: 'biz-1'),
      repo: repo,
      picker: FakePhotoPicker(galleryPath: '/tmp/hero.png'),
      compressor: FakePhotoCompressor(),
    );
    await tester.tap(find.byKey(const Key('open-brand-screen')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('hero-pick-gallery')));
    await tester.pumpAndSettle();

    expect(find.text('Up to 12 photos. Delete one to add more.'), findsOneWidget);
    expect(repo.puts, isEmpty);
    expect(find.byKey(const Key('hero-pick-gallery')), findsOneWidget);
  });
}
