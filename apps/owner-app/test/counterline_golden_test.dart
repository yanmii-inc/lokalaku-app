// Golden / visual parity checks for Counterline screens (TASK-MOB-044..050)
// rendered at 390x844 (mobile) and 1280x1024 (desktop) with bundled fonts.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/call_log_repository.dart';
import 'package:lokalaku/data/feed_repository.dart';
import 'package:lokalaku/demo/demo_mode.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/features/calls/on_call_screen.dart';
import 'package:lokalaku/features/calls/voice_call_controller.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/screens/waiting_line_view.dart';

import 'fakes.dart';

class _EnLocaleController extends LocaleController {
  @override
  Future<Locale?> build() async => const Locale('en');
}

Future<void> _loadBundledFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    Future<void> load(String family, String path) async {
      final data = await File(path).readAsBytes();
      final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(data)));
      await loader.load();
    }

    await load('Fraunces', 'assets/fonts/Fraunces.ttf');
    await load('Plus Jakarta Sans', 'assets/fonts/PlusJakartaSans.ttf');
    await load('Source Code Pro', 'assets/fonts/SourceCodePro.ttf');
  });
}

Future<void> _pumpDemoHome(WidgetTester tester, {required Size size}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await _loadBundledFonts(tester);

  final container = ProviderContainer(
    overrides: [
      localeProvider.overrideWith(() => _EnLocaleController()),
      storageProvider.overrideWith((ref) async => FakeStorage()),
      configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
      callLogNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 18, 10, 42)),
      feedNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 18, 10, 42).toLocal()),
      counterlineWaitNowProvider.overrideWithValue(() => DateTime.utc(2026, 12, 18, 10, 41)),
      demoSessionProvider.overrideWith((ref) {
        final controller = DemoSessionController();
        controller.enter(DemoRole.owner, now: DateTime.utc(2026, 12, 18, 10, 42));
        return controller;
      }),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomeScreen(
          active: BusinessMembership(businessId: 'demo-biz-1', role: 'owner'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('golden: mobile Waiting Line (390x844)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(390, 844));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/waiting_line_mobile.png'),
    );
  });

  testWidgets('golden: mobile Active Chat (390x844)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('active-chat-strip')));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/active_chat_mobile.png'),
    );
  });

  testWidgets('golden: mobile Customers (390x844)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('shell-nav-customers')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/customers_mobile.png'));
  });

  testWidgets('golden: mobile Calls (390x844)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('shell-nav-calls')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/calls_mobile.png'));
  });

  testWidgets('golden: desktop 3-pane Active Chat (1280x1024)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(1280, 1024));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/active_chat_desktop.png'),
    );
  });

  testWidgets('golden: desktop Calls (1280x1024)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(1280, 1024));
    await tester.tap(find.byKey(const Key('rail-nav-calls')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/calls_desktop.png'));
  });

  testWidgets('golden: mobile Feed (390x844)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-feed')));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await precacheImage(const AssetImage('assets/feed/feed_photo.png'), ctx);
      await precacheImage(const AssetImage('assets/feed/feed_video.png'), ctx);
    });
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/feed_mobile.png'));
  });

  testWidgets('golden: desktop Feed (1280x1024)', (tester) async {
    await _pumpDemoHome(tester, size: const Size(1280, 1024));
    await tester.tap(find.byKey(const Key('rail-nav-shop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-feed')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/feed_desktop.png'));
  });

  testWidgets('golden: mobile On-Call (390x844)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _loadBundledFonts(tester);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final callCtrl = container.read(voiceCallControllerProvider.notifier);
    callCtrl.startIncoming(
      const VoiceCallSession(
        id: 'call-1',
        businessId: 'demo-biz-1',
        businessName: 'Cedar St. Optical',
        visitorId: 'demo-vis-1',
        visitorName: 'Daniel Park',
        visitorVerified: true,
        topic: 'Progressive lens pickup',
        visits: 6,
        counterNote: 'Rx on file · Ready at counter',
        queueCount: 2,
        nextCaller: VoiceCallNext(
          visitorId: 'demo-vis-3',
          visitorName: 'Marcus Vance',
          topic: 'Nose pad swap',
          waitingSeconds: 60,
        ),
      ),
    );
    callCtrl.accept();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const OnCallScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/on_call_mobile.png'));
  });
}
