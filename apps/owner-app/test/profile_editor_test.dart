// Widget tests for the profile editor (TASK-MOB-003): rendering, dirty
// guard, save payload (incl. hidden M002 fields passing through), hours
// toggling, services CRUD and localized validation.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/profile_models.dart';
import 'package:lokalaku/data/profile_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/data/photo_repository.dart';
import 'package:lokalaku/screens/photos_screen.dart';
import 'package:lokalaku/screens/profile_editor_screen.dart';

import 'fakes.dart';

BusinessProfile fixture() => const BusinessProfile(
  name: 'Warung Budi Jaya',
  category: 'Makanan & Minuman',
  description: 'Masakan rumahan',
  address: 'Jl. Melati No. 12',
  lat: -6.4,
  lng: 106.8,
  hours: [OpeningHour(day: 1, open: '08:00', close: '17:00')],
  services: [ServiceItem(name: 'Kopi Susu', price: 'Rp 15.000')],
  contact: ContactOptions(
    webChat: true,
    voiceCall: false,
    requestCallback: true,
    whatsappNumber: '+62 811',
    telNumber: '+62 812',
  ),
  autoreplyText: 'Halo, om',
  expectedReplyMinutes: 30,
);

/// System back: routes through Navigator.maybePop, so the PopScope guard
/// is exercised exactly as on-device. The leading pump flushes pending
/// rebuilds first (a device always has a frame between edit and back).
Future<void> goBack(WidgetTester tester) async {
  await tester.pump();
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Finder editorKey(String key) => find.byKey(Key(key), skipOffstage: false);

Future<FakeProfileRepository> pumpEditor(
  WidgetTester tester, {
  BusinessProfile? existing,
  List<Override> extraOverrides = const [],
}) async {
  // Tall surface: the whole form renders on-screen, so taps need no
  // scrolling (nested TextField scrollables win the drag arena anyway).
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final repo = FakeProfileRepository(existing: existing ?? fixture());
  // The editor is hosted under a pushed route — system-back semantics
  // (Navigator.maybePop) only apply to pushed routes, matching how the
  // home shell opens it.
  await tester.pumpWidget(
    ProviderScope(
      overrides: [profileRepositoryProvider.overrideWithValue(repo), ...extraOverrides],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => const ProfileEditorScreen(businessId: 'biz-1')),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  // Pumps for the route animation and the _load microtask + populate.
  await tester.pumpAndSettle();
  await tester.pump();
  await tester.pump();
  return repo;
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('editor-save')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the loaded profile', (tester) async {
    await pumpEditor(tester);
    expect(find.text('Warung Budi Jaya'), findsOneWidget);
    expect(
      tester.widget<Switch>(find.byKey(const Key('editor-day-1'), skipOffstage: false)).value,
      isTrue,
    );
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('editor-voicecall'), skipOffstage: false))
          .value,
      isFalse,
    );
    expect(find.textContaining('Pin:'), findsOneWidget); // -6.4, 106.8 set
  });

  testWidgets('legacy category outside fixed list renders and saves', (tester) async {
    final legacy = fixture().copyWith(category: 'Coffee shop');
    final repo = await pumpEditor(tester, existing: legacy);
    expect(tester.takeException(), isNull);
    expect(find.text('Coffee shop'), findsWidgets);
    await tester.enterText(find.byKey(const Key('editor-name')), 'Kedai Kopi');
    await save(tester);
    expect(repo.saved.single.name, 'Kedai Kopi');
    expect(repo.saved.single.category, 'Coffee shop');
  });

  testWidgets('clean form pops without a dialog', (tester) async {
    await pumpEditor(tester);
    await goBack(tester);
    expect(find.byType(ProfileEditorScreen), findsNothing);
  });

  testWidgets('dirty form asks, stay keeps, discard pops', (tester) async {
    await pumpEditor(tester);
    await tester.enterText(find.byKey(const Key('editor-name')), 'Ganti');
    await goBack(tester);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('editor-stay')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileEditorScreen), findsOneWidget);
    await goBack(tester);
    await tester.tap(find.byKey(const Key('editor-discard')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileEditorScreen), findsNothing);
  });

  testWidgets('save persists the edited payload incl. hidden fields', (tester) async {
    final repo = await pumpEditor(tester);
    await tester.enterText(find.byKey(const Key('editor-name')), 'Warung Reborn');
    await tester.tap(find.byKey(const Key('editor-day-2')));
    await tester.pump();
    await save(tester);
    expect(find.text('Saved'), findsOneWidget);
    final saved = repo.saved.single;
    expect(saved.name, 'Warung Reborn');
    expect(saved.hours.map((h) => h.day), containsAll(const [1, 2]));
    // M002 fields pass through untouched (hidden in the editor).
    expect(saved.contact.whatsappNumber, '+62 811');
    expect(saved.contact.telNumber, '+62 812');
    expect(saved.contact.voiceCall, isFalse);
    expect(saved.expectedReplyMinutes, 30);
    // After save the form is clean again.
    await goBack(tester);
    expect(find.byType(ProfileEditorScreen), findsNothing);
  });

  testWidgets('hours editor adds default hours and removes on untoggle', (tester) async {
    final repo = await pumpEditor(tester);
    await tester.tap(find.byKey(const Key('editor-day-3')));
    await tester.pump();
    expect(find.text('08:00'), findsWidgets); // default open time shown
    await tester.tap(find.byKey(const Key('editor-day-1'))); // untoggle Mon
    await tester.pump();
    await save(tester);
    final saved = repo.saved.single;
    expect(saved.hours.map((h) => h.day), [3]);
    expect(saved.hours.single, const OpeningHour(day: 3, open: '08:00', close: '17:00'));
  });

  testWidgets('photos section opens the photo manager and returns', (tester) async {
    final photos = FakePhotoRepository();
    await pumpEditor(
      tester,
      extraOverrides: [
        photoRepositoryProvider.overrideWithValue(photos),
        assetBaseUrlProvider.overrideWithValue('https://assets.test'),
      ],
    );

    await tester.tap(editorKey('editor-photos'));
    await tester.pumpAndSettle();

    expect(find.byType(PhotosScreen), findsOneWidget);
    expect(find.text('0/12'), findsOneWidget);

    await goBack(tester);
    expect(find.byType(ProfileEditorScreen), findsOneWidget);
  });

  testWidgets('services add, edit and remove with sort renumbering', (tester) async {
    final repo = await pumpEditor(tester);
    await tester.tap(find.byKey(const Key('editor-add-service')));
    await tester.pumpAndSettle();
    final nameField = find
        .descendant(
          of: find.byKey(const Key('editor-service-1'), skipOffstage: false),
          matching: find.byType(TextField),
          skipOffstage: false,
        )
        .first;
    await tester.enterText(nameField, 'Nasi Uduk');
    await tester.pump();
    await save(tester);
    var saved = repo.saved.single;
    expect(saved.services.map((s) => s.name), ['Kopi Susu', 'Nasi Uduk']);
    expect(saved.services[1].sort, 1);
    // Removing the first row renumbers the rest.
    await tester.tap(find.byKey(const Key('editor-remove-service-0')));
    await tester.pumpAndSettle();
    await save(tester);
    saved = repo.saved.last;
    expect(saved.services.single.name, 'Nasi Uduk');
    expect(saved.services.single.sort, 0);
  });

  testWidgets('validation blocks saving: empty name, bad minutes', (tester) async {
    final repo = await pumpEditor(tester);
    await tester.enterText(find.byKey(const Key('editor-name')), '   ');
    await save(tester);
    expect(find.text('Partner name is required'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await tester.enterText(find.byKey(const Key('editor-name')), 'Ok');
    await tester.enterText(find.byKey(const Key('editor-minutes')), '0');
    await save(tester);
    expect(find.text('Enter a number between 1 and 480'), findsOneWidget);
    expect(repo.saved, isEmpty);

    await tester.enterText(find.byKey(const Key('editor-minutes')), '500');
    await save(tester);
    expect(repo.saved, isEmpty);

    await tester.enterText(find.byKey(const Key('editor-minutes')), '45');
    await save(tester);
    expect(repo.saved, hasLength(1));
  });

  group('contact settings (TASK-MOB-013 AC2)', () {
    testWidgets('loads stored numbers and toggles into the form', (tester) async {
      const loaded = BusinessProfile(
        name: 'Warung Budi Jaya',
        whatsapp: '+62 811 234 5678',
        contactPhone: '08123456789',
        whatsappEnabled: true,
        telEnabled: false,
      );
      await pumpEditor(tester, existing: loaded);
      expect(
        tester.widget<TextField>(find.byKey(const Key('editor-whatsapp'))).controller!.text,
        '+62 811 234 5678',
      );
      expect(
        tester.widget<TextField>(find.byKey(const Key('editor-tel'))).controller!.text,
        '08123456789',
      );
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const Key('editor-whatsapp-enabled'), skipOffstage: false),
            )
            .value,
        isTrue,
      );
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const Key('editor-tel-enabled'), skipOffstage: false),
            )
            .value,
        isFalse,
      );
    });

    testWidgets('saves numbers + toggles alongside the rest', (tester) async {
      final repo = await pumpEditor(tester);
      await tester.enterText(find.byKey(const Key('editor-whatsapp')), '+62 811 234 5678');
      await tester.enterText(find.byKey(const Key('editor-tel')), '0812345');
      await tester.tap(find.byKey(const Key('editor-whatsapp-enabled'), skipOffstage: false));
      await tester.pump();
      await save(tester);
      final saved = repo.saved.single;
      expect(saved.whatsapp, '+62 811 234 5678');
      expect(saved.contactPhone, '0812345');
      expect(saved.whatsappEnabled, isTrue);
      expect(saved.telEnabled, isFalse);
    });

    testWidgets('validation-lite: format, digit floor, missing numbers', (tester) async {
      final repo = await pumpEditor(tester);

      // Bad charset rejected before anything saves.
      await tester.enterText(find.byKey(const Key('editor-whatsapp')), 'abc');
      await save(tester);
      expect(find.text('Use digits, spaces, + or - (7-20 characters)'), findsOneWidget);
      expect(repo.saved, isEmpty);

      // Enabled WhatsApp needs the number first.
      await tester.enterText(find.byKey(const Key('editor-whatsapp')), '');
      await tester.tap(find.byKey(const Key('editor-whatsapp-enabled'), skipOffstage: false));
      await tester.pump();
      await save(tester);
      expect(find.text('Enter the WhatsApp number before enabling WhatsApp'), findsOneWidget);
      expect(repo.saved, isEmpty);

      // Enabled WhatsApp with < 8 digits cannot build a wa.me link
      // ('0811-234' passes the format check but only 7 digits remain).
      await tester.enterText(find.byKey(const Key('editor-whatsapp')), '0811-234');
      await save(tester);
      expect(find.text('WhatsApp number needs at least 8 digits'), findsOneWidget);
      expect(repo.saved, isEmpty);

      // Enabled call button without a tel number is a dead toggle too.
      await tester.enterText(find.byKey(const Key('editor-whatsapp')), '');
      await tester.tap(find.byKey(const Key('editor-whatsapp-enabled'), skipOffstage: false));
      await tester.pump();
      await tester.tap(find.byKey(const Key('editor-tel-enabled'), skipOffstage: false));
      await tester.pump();
      await save(tester);
      expect(find.text('Enter the phone number before enabling the call button'), findsOneWidget);
      expect(repo.saved, isEmpty);

      // All clear: both fields valid, both toggles on.
      await tester.enterText(find.byKey(const Key('editor-whatsapp')), '+62 811 234 5678');
      await tester.enterText(find.byKey(const Key('editor-tel')), '0812345');
      await tester.tap(find.byKey(const Key('editor-whatsapp-enabled'), skipOffstage: false));
      await tester.pump();
      await save(tester);
      expect(repo.saved, hasLength(1));
      expect(repo.saved.single.whatsappEnabled, isTrue);
      expect(repo.saved.single.telEnabled, isTrue);
    });
  });
}
