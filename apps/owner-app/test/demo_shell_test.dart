// Demo role shell tests (TASK-MOB-042 AC1–AC3): role-aware navigation,
// inbox filters, callback detail handling, owner-only states, and the local
// tenant-site preview. Everything runs through the TASK-MOB-015 demo
// repositories, so no production service is touched.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/profile_models.dart';
import 'package:lokalaku/data/site_content_models.dart';
import 'package:lokalaku/demo/demo_fixtures.dart';
import 'package:lokalaku/demo/demo_mode.dart';
import 'package:lokalaku/demo/demo_repositories.dart';
import 'package:lokalaku/demo/demo_shell.dart';
import 'package:lokalaku/demo/demo_site_preview.dart';
import 'package:lokalaku/demo/demo_tabs.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/features/publish/publish_screen.dart';
import 'package:lokalaku/l10n/app_localizations.dart';

/// Demo session used by the overrides: repositories come from this store.
DemoSession _session(DemoRole role) =>
    DemoSession(role: role, store: DemoFixtureStore(), generation: 1);

/// Scope with demo repositories and an active demo session provider so
/// role guards behave as they do in the running app.
Widget _scope(Widget child, {DemoRole role = DemoRole.owner}) {
  final session = _session(role);
  return ProviderScope(
    overrides: [
      ...buildDemoOverrides(session: session, onExit: () {}),
      demoSessionProvider.overrideWith((ref) {
        final controller = DemoSessionController();
        controller.enter(role);
        return controller;
      }),
    ],
    child: MaterialApp(
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      home: child,
    ),
  );
}

Widget _shell(DemoRole role) => _scope(
  DemoShell(businessId: kDemoBusinessId, role: role),
  role: role,
);

void main() {
  testWidgets('owner shell exposes owner destinations and the inbox fixtures', (tester) async {
    await tester.pumpWidget(_shell(DemoRole.owner));
    await tester.pumpAndSettle();

    expect(find.text('Mode demo · Pemilik'), findsOneWidget);
    expect(find.byKey(const Key('demo-nav-inbox')), findsOneWidget);
    expect(find.byKey(const Key('demo-nav-business')), findsOneWidget);
    expect(find.byKey(const Key('demo-nav-team')), findsOneWidget);
    expect(find.byKey(const Key('demo-nav-more')), findsOneWidget);
    expect(find.byKey(const Key('demo-nav-availability')), findsNothing);

    // Inbox is the landing tab and shows both item types.
    expect(find.text('Pengunjung Contoh 1'), findsOneWidget);
    expect(find.text('Rina (Demo)'), findsOneWidget);
    expect(find.byKey(const Key('callback-done-demo-cb-1')), findsOneWidget);
  });

  testWidgets('inbox filters narrow the queue to chats or callbacks', (tester) async {
    await tester.pumpWidget(_shell(DemoRole.owner));
    await tester.pumpAndSettle();

    // Callback-only: chat rows and the combined header disappear.
    await tester.tap(find.text('Callback'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('callback-list')), findsOneWidget);
    expect(find.text('Pengunjung Contoh 1'), findsNothing);
    expect(find.byKey(const Key('callbacks-section')), findsNothing);

    // Chat-only: callbacks disappear, the chat list stays.
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inbox-list')), findsOneWidget);
    expect(find.text('Rina (Demo)'), findsNothing);
  });

  testWidgets('callback detail marks done and drops its actions', (tester) async {
    await tester.pumpWidget(_shell(DemoRole.owner));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('callback-tile-demo-cb-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('callback-detail')), findsOneWidget);
    expect(find.text('Minta info paket kopi kantor'), findsOneWidget);
    expect(find.byKey(const Key('callback-detail-done')), findsOneWidget);

    await tester.tap(find.byKey(const Key('callback-detail-done')));
    await tester.pumpAndSettle();

    // Handled: the status flips, the actions are gone, no false "new".
    expect(find.text('Selesai'), findsWidgets);
    expect(find.byKey(const Key('callback-detail-done')), findsNothing);
    expect(find.byKey(const Key('callback-detail-call')), findsNothing);

    // The queue reflects the acknowledged write.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('callback-done-demo-cb-1')), findsNothing);
  });

  testWidgets('business tab shows publish readiness and opens the demo preview', (tester) async {
    await tester.pumpWidget(_shell(DemoRole.owner));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('demo-nav-business')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('business-tab')), findsOneWidget);
    expect(find.text('Kesiapan terbit'), findsOneWidget);
    expect(find.text('Profil lengkap'), findsOneWidget);
    expect(find.text('Konten sudah ditinjau'), findsOneWidget);
    expect(find.text('Situs sudah terbit'), findsOneWidget);

    // The publish row is below the fold; opening it uses the local preview.
    final row = find.byKey(const Key('business-row-publish'));
    await tester.dragUntilVisible(
      row,
      find.byKey(const Key('business-tab')),
      const Offset(0, -200),
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('demo-site-preview')), findsOneWidget);
  });

  testWidgets('team tab shows members, coverage, and the manage path', (tester) async {
    await tester.pumpWidget(_shell(DemoRole.owner));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('demo-nav-team')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('team-tab')), findsOneWidget);
    expect(find.text('Budi (Demo Owner)'), findsOneWidget);
    expect(find.text('Sari (Demo Staff)'), findsOneWidget);
    expect(find.text('Tim siap menerima pesan'), findsWidgets);
    expect(find.byKey(const Key('team-pending-invites')), findsOneWidget);

    await tester.tap(find.byKey(const Key('team-manage')));
    await tester.pumpAndSettle();
    expect(find.text('Andi (Calon Staff)'), findsOneWidget);
  });

  testWidgets('staff shell hides owner destinations and shows availability', (tester) async {
    await tester.pumpWidget(_shell(DemoRole.staff));
    await tester.pumpAndSettle();

    expect(find.text('Mode demo · Staf'), findsOneWidget);
    expect(find.byKey(const Key('demo-nav-business')), findsNothing);
    expect(find.byKey(const Key('demo-nav-team')), findsNothing);

    await tester.tap(find.byKey(const Key('demo-nav-availability')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('availability-tab')), findsOneWidget);
    expect(find.byKey(const Key('home-on-duty')), findsOneWidget);
    expect(find.byKey(const Key('availability-reachability')), findsOneWidget);
    expect(find.byKey(const Key('more-insights')), findsNothing);
  });

  testWidgets('owner-only surface renders a permission state for staff', (tester) async {
    await tester.pumpWidget(
      _scope(
        const Scaffold(body: BusinessTab(businessId: kDemoBusinessId)),
        role: DemoRole.staff,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('owner-only-notice')), findsOneWidget);
    expect(find.text('Khusus pemilik'), findsOneWidget);
    expect(find.byKey(const Key('business-readiness')), findsNothing);
  });

  testWidgets('publish screen renders the local preview instead of a WebView', (tester) async {
    await tester.pumpWidget(
      _scope(const PublishScreen(businessId: kDemoBusinessId), role: DemoRole.owner),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('demo-site-preview')), findsOneWidget);
    expect(find.text('Pratinjau demo lokal — tanpa jaringan.'), findsOneWidget);
  });

  testWidgets('demo preview follows the PRD section order', (tester) async {
    const profile = BusinessProfile(
      name: 'Toko Kopi Contoh (Demo)',
      category: 'Kopi & Camilan',
      description: 'Profil bisnis sintetis.',
      address: 'Jl. Contoh Raya No. 123',
      lat: -6.2,
      lng: 106.8,
      hours: [OpeningHour(day: 1, open: '08:00', close: '21:00')],
      services: [ServiceItem(name: 'Kopi Susu Contoh', price: 'Rp 18.000')],
    );
    const content = SiteContent(
      headline: 'Toko Kopi Contoh (Demo)',
      about: 'Kedai kopi fiktif.',
      services: [SiteServiceItem(name: 'Kopi Susu Contoh', description: 'Rp 18.000')],
      seoTitle: 'Toko Kopi Contoh',
      metaDescription: 'Situs demo.',
      quickAnswers: ['Buka setiap hari kerja 08.00–21.00.'],
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: DemoSitePreview(
              profile: profile,
              content: content,
              // Monday, 10:00 — inside the fixture's opening hours.
              now: DateTime(2026, 12, 14, 10),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Buka sekarang'), findsOneWidget);
    expect(find.byKey(const Key('preview-footer')), findsOneWidget);

    double top(String label) => tester.getTopLeft(find.text(label)).dy;
    expect(top('Pertanyaan cepat'), lessThan(top('Tentang')));
    expect(top('Tentang'), lessThan(top('Layanan')));
    expect(top('Layanan'), lessThan(top('Galeri')));
    expect(top('Galeri'), lessThan(top('Jam & lokasi')));
    expect(top('Jam & lokasi'), lessThan(top('Kontak')));
  });

  testWidgets('more tab opens the demo On-Call preview with accept and end controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 884);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_shell(DemoRole.owner));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('demo-nav-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('more-on-call-demo')), findsOneWidget);

    await tester.tap(find.byKey(const Key('more-on-call-demo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('on-call-screen')), findsOneWidget);
    expect(find.text('Panggilan masuk'), findsOneWidget);
    expect(find.text('Pengunjung Contoh 1'), findsWidgets);
    expect(find.byKey(const Key('call-next-card')), findsOneWidget);
    expect(find.text('Berikutnya: Rina (Demo)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('call-accept')));
    await tester.pump();
    expect(find.byKey(const Key('call-timer')), findsOneWidget);
    expect(find.byKey(const Key('call-end')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:02'), findsOneWidget);

    await tester.tap(find.byKey(const Key('call-end')));
    await tester.pump();
    expect(find.byKey(const Key('call-ended-state')), findsOneWidget);
  });

  test('isBusinessOpen respects the stored day window', () {
    const profile = BusinessProfile(
      name: 'Demo',
      hours: [OpeningHour(day: 1, open: '08:00', close: '21:00')],
    );
    expect(isBusinessOpen(profile, DateTime(2026, 12, 14, 10)), isTrue);
    expect(isBusinessOpen(profile, DateTime(2026, 12, 14, 22)), isFalse);
    // Tuesday is not in the schedule.
    expect(isBusinessOpen(profile, DateTime(2026, 12, 15, 10)), isFalse);
  });
}
