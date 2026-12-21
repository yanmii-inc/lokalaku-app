// Widget tests for the photo manager (TASK-MOB-004 AC1-AC5).
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/photo_models.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/photos_screen.dart';

import 'fakes.dart';

Photo photo(
  String id, {
  int sort = 0,
  bool hero = false,
  bool logo = false,
  String? alt,
  Map<String, String> variants = const {},
}) {
  return Photo(
    id: id,
    storageKey: 'biz-1/$id/original',
    sort: sort,
    isHero: hero,
    isLogo: logo,
    altText: alt,
    variants: variants,
  );
}

Future<void> pumpScreen(
  WidgetTester tester, {
  required FakePhotoRepository repo,
  FakePhotoPicker? picker,
  FakePhotoCompressor? compressor,
}) async {
  await tester.pumpWidget(
    // 3.44 semantics bookkeeping trips on long reorderable lists; these
    // tests assert widgets, not semantics.
    ProviderScope(
      overrides: [
        photoRepositoryProvider.overrideWithValue(repo),
        if (picker != null) photoPickerProvider.overrideWithValue(picker),
        if (compressor != null) photoCompressorProvider.overrideWithValue(compressor),
        assetBaseUrlProvider.overrideWithValue('https://assets.test'),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PhotosScreen(businessId: 'biz-1'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// testWidgets with semantics off: Flutter 3.44's semantics bookkeeping
/// asserts on long reorderable lists, and these tests inspect widgets
/// directly rather than the semantics tree.
void uiTest(String description, WidgetTesterCallback callback) =>
    testWidgets(description, callback, semanticsEnabled: false);

void main() {
  uiTest('renders photos; processed shows image, pending shows AC5 processing state', (
    tester,
  ) async {
    final repo = FakePhotoRepository(
      existing: [
        photo('p-1', sort: 0, alt: 'Depan toko', variants: {'800': 'biz-1/p-1/800.webp'}),
        photo('p-2', sort: 1),
      ],
    );
    await pumpScreen(tester, repo: repo);

    expect(find.text('2/12'), findsOneWidget);
    expect(find.text('Depan toko'), findsOneWidget);
    expect(find.text('Processing…'), findsOneWidget); // p-2 has no variants
    // The processed photo builds a public assets URL from the config base.
    expect(find.byType(Image), findsOneWidget);
  });

  uiTest('AC1: at 12 photos the add buttons give way to the cap message', (tester) async {
    final repo = FakePhotoRepository(existing: List.generate(12, (i) => photo('p-$i', sort: i)));
    await pumpScreen(tester, repo: repo);

    expect(find.text('12/12'), findsOneWidget);
    expect(find.byKey(const Key('photos-cap')), findsOneWidget);
    expect(find.byKey(const Key('photos-add-camera')), findsNothing);
    expect(find.byKey(const Key('photos-add-gallery')), findsNothing);
  });

  uiTest('logo rows stay out of gallery count, list, reorder, and cap', (tester) async {
    final repo = FakePhotoRepository(
      existing: [
        photo('logo-1', sort: 0, logo: true, alt: 'Logo toko'),
        photo('p-1', sort: 1, alt: 'Depan'),
        photo('p-2', sort: 2, alt: 'Dalam'),
        photo('p-3', sort: 3, alt: 'Samping'),
      ],
    );
    await pumpScreen(tester, repo: repo);

    expect(find.text('3/12'), findsOneWidget);
    expect(find.text('Logo toko'), findsNothing);
    expect(find.text('Depan'), findsOneWidget);
    expect(find.text('Dalam'), findsOneWidget);
    expect(find.text('Samping'), findsOneWidget);

    await tester.drag(find.byKey(const Key('photo-drag-0')), const Offset(0, 180));
    await tester.pumpAndSettle();

    expect(repo.reorderCalls.single, ['p-2', 'p-1', 'p-3']);
    expect(find.text('Logo toko'), findsNothing);
  });

  uiTest('AC1+AC2+AC3: gallery pick compresses, uploads bytes, refreshes', (tester) async {
    final repo = FakePhotoRepository();
    final picker = FakePhotoPicker(galleryPath: '/tmp/shop.jpg');
    final compressor = FakePhotoCompressor(result: Uint8List.fromList(const [9, 9, 9]));
    await pumpScreen(tester, repo: repo, picker: picker, compressor: compressor);

    await tester.tap(find.byKey(const Key('photos-add-gallery')));
    await tester.pumpAndSettle();

    expect(picker.calls, ['gallery']);
    expect(compressor.calls, ['/tmp/shop.jpg']);
    expect(repo.begun, hasLength(1));
    expect(repo.begun.single.businessId, 'biz-1');
    expect(repo.puts.single.bytes, Uint8List.fromList(const [9, 9, 9]));
    expect(repo.puts.single.storageKey, 'biz-1/photo-new-1/original');
    expect(repo.listCalls, 2); // initial + invalidate after upload
    expect(find.text('1/12'), findsOneWidget);
  });

  uiTest('AC3: failed upload is retryable with a fresh signed URL', (tester) async {
    final repo = FakePhotoRepository()..putFailures = 1;
    final picker = FakePhotoPicker(cameraPath: '/tmp/cam.jpg');
    final compressor = FakePhotoCompressor();
    await pumpScreen(tester, repo: repo, picker: picker, compressor: compressor);

    await tester.tap(find.byKey(const Key('photos-add-camera')));
    await tester.pumpAndSettle();

    expect(find.text('Upload failed'), findsOneWidget);
    expect(find.byKey(const Key('upload-retry-0')), findsOneWidget);
    expect(repo.puts, isEmpty);

    await tester.tap(find.byKey(const Key('upload-retry-0')));
    await tester.pumpAndSettle();

    // Retry = cancel the dangling row, begin again, put again.
    expect(repo.cancels, ['photo-new-1']);
    expect(repo.begun, hasLength(2));
    expect(repo.puts.single.storageKey, 'biz-1/photo-new-2/original');
    expect(repo.listCalls, 2);
    expect(find.text('Upload failed'), findsNothing);
  });

  uiTest('AC3: compression failure retries from source, never empty bytes', (tester) async {
    final repo = FakePhotoRepository();
    final picker = FakePhotoPicker(galleryPath: '/tmp/photo.jpg');
    final compressor = FakePhotoCompressor(failFirst: true);
    await pumpScreen(tester, repo: repo, picker: picker, compressor: compressor);

    await tester.tap(find.byKey(const Key('photos-add-gallery')));
    await tester.pumpAndSettle();

    // Compression failed before a row existed; no empty upload is attempted.
    expect(find.text('Upload failed'), findsOneWidget);
    expect(repo.begun, isEmpty);
    expect(repo.puts, isEmpty);

    await tester.tap(find.byKey(const Key('upload-retry-0')));
    await tester.pumpAndSettle();

    expect(compressor.calls, ['/tmp/photo.jpg', '/tmp/photo.jpg']);
    expect(repo.begun, hasLength(1));
    expect(repo.puts.single.bytes, isNotEmpty);
    expect(find.text('Upload failed'), findsNothing);
  });

  uiTest('AC3: cancel discards the slot and its dangling row', (tester) async {
    final repo = FakePhotoRepository()..putFailures = 1;
    final picker = FakePhotoPicker(galleryPath: '/tmp/x.jpg');
    await pumpScreen(tester, repo: repo, picker: picker, compressor: FakePhotoCompressor());

    await tester.tap(find.byKey(const Key('photos-add-gallery')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('upload-cancel-0')));
    await tester.pumpAndSettle();

    expect(repo.cancels, ['photo-new-1']);
    expect(find.text('Upload failed'), findsNothing);
    expect(find.text('0/12'), findsOneWidget);
  });

  uiTest('AC3: server-side cap surfaces the localized message', (tester) async {
    final repo = FakePhotoRepository()..capReached = true;
    final picker = FakePhotoPicker(galleryPath: '/tmp/x.jpg');
    await pumpScreen(tester, repo: repo, picker: picker, compressor: FakePhotoCompressor());

    await tester.tap(find.byKey(const Key('photos-add-gallery')));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Up to 12 photos. Delete one to add more.'), findsOneWidget);
    expect(find.text('0/12'), findsOneWidget); // slot dropped
  });

  uiTest('AC5: pending photos poll until variants arrive, then stop', (tester) async {
    final repo = FakePhotoRepository(existing: [photo('p-1')]);
    await pumpScreen(tester, repo: repo);

    expect(repo.listCalls, 1);
    expect(find.text('Processing…'), findsOneWidget);

    // Worker finishes between polls; the next tick refreshes the row.
    repo.existing = [
      photo('p-1', variants: {'800': 'biz-1/p-1/800.webp'}),
    ];
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(repo.listCalls, 2);
    expect(find.text('Processing…'), findsNothing);
    expect(find.byType(Image), findsOneWidget);

    // No pending rows remain, so polling stops.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(repo.listCalls, 2);
  });

  uiTest('AC4: hero tap marks that photo; star reflects state', (tester) async {
    final repo = FakePhotoRepository(
      existing: [photo('p-1', sort: 0, hero: true), photo('p-2', sort: 1)],
    );
    await pumpScreen(tester, repo: repo);

    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.byIcon(Icons.star_border), findsOneWidget);

    await tester.tap(find.byKey(const Key('photo-hero-1')));
    await tester.pumpAndSettle();

    expect(repo.heroCalls, ['p-2']);
  });

  uiTest('AC4: alt text editable inline via sheet', (tester) async {
    final repo = FakePhotoRepository(existing: [photo('p-1', sort: 0, alt: 'Lama')]);
    await pumpScreen(tester, repo: repo);

    await tester.tap(find.byKey(const Key('photo-alt-0')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('photo-alt-field')), 'Depan toko');
    await tester.tap(find.byKey(const Key('photo-alt-save')));
    await tester.pumpAndSettle();

    expect(repo.altCalls.single.photoId, 'p-1');
    expect(repo.altCalls.single.altText, 'Depan toko');
  });

  uiTest('AC4: delete asks for confirmation then removes', (tester) async {
    final repo = FakePhotoRepository(existing: [photo('p-1', sort: 0)]);
    await pumpScreen(tester, repo: repo);

    await tester.tap(find.byKey(const Key('photo-delete-0')));
    await tester.pumpAndSettle();
    expect(repo.deletes, isEmpty); // not yet confirmed

    await tester.tap(find.byKey(const Key('photo-delete-confirm')));
    await tester.pumpAndSettle();

    expect(repo.deletes, ['p-1']);
    expect(find.text('Photo deleted'), findsOneWidget);
  });

  uiTest('AC4: dragging a row persists the new order', (tester) async {
    final repo = FakePhotoRepository(
      existing: [photo('p-1', sort: 0), photo('p-2', sort: 1), photo('p-3', sort: 2)],
    );
    await pumpScreen(tester, repo: repo);

    await tester.drag(find.byKey(const Key('photo-drag-0')), const Offset(0, 180));
    await tester.pumpAndSettle();

    expect(repo.reorderCalls, hasLength(1));
    expect(repo.reorderCalls.single, ['p-2', 'p-1', 'p-3']);
  });
}
