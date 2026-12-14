// Tests for TASK-MOB-015: fixture-backed owner & staff demo mode.
// Verifies demo entry without Supabase, representative fixture rendering,
// local actions (reply + callback mark-done), reset behavior, and isolation.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/demo/demo_fixtures.dart';
import 'package:lokalaku/demo/demo_mode.dart';
import 'package:lokalaku/main.dart';
import 'package:lokalaku/providers/config_provider.dart';

import 'fakes.dart';

Widget _buildOfflineApp({FakeStorage? storage}) {
  return ProviderScope(
    overrides: [
      configProvider.overrideWith((ref) => Future.error(StateError('offline'))),
      storageProvider.overrideWith((ref) async => storage ?? FakeStorage()),
    ],
    child: const LokalakuApp(),
  );
}

void main() {
  testWidgets(
    'AC1: developer enters owner & staff demo offline without Supabase and sees fixtures',
    (tester) async {
      await tester.pumpWidget(_buildOfflineApp());
      await tester.pumpAndSettle();

      // Boot screen shows retry + developer demo entry buttons when offline.
      expect(find.byKey(const Key('demo-enter-owner')), findsOneWidget);
      expect(find.byKey(const Key('demo-enter-staff')), findsOneWidget);

      // Enter owner demo mode.
      await tester.tap(find.byKey(const Key('demo-enter-owner')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('demo-banner')), findsOneWidget);
      expect(find.text('DEMO (Owner)'), findsOneWidget);
      expect(find.byKey(const Key('home-inbox')), findsOneWidget);
      expect(find.byKey(const Key('home-team')), findsOneWidget);
      expect(find.byKey(const Key('home-edit-profile')), findsOneWidget);

      // Open TeamScreen and verify synthetic roster + pending invite.
      await tester.tap(find.byKey(const Key('home-team')));
      await tester.pumpAndSettle();
      expect(find.text('Budi (Demo Owner)'), findsOneWidget);
      expect(find.text('Sari (Demo Staff)'), findsOneWidget);
      expect(find.text('Andi (Calon Staff)'), findsOneWidget);

      // Back to HomeScreen, then open InboxScreen and verify conversations + callbacks.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home-inbox')));
      await tester.pumpAndSettle();
      expect(find.text('Pengunjung Contoh 1'), findsOneWidget);
      expect(find.text('Rina (Demo)'), findsOneWidget);

      // Back to HomeScreen and exit demo.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('demo-exit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('demo-enter-owner')), findsOneWidget);

      // Enter staff demo mode and verify staff role gating.
      await tester.tap(find.byKey(const Key('demo-enter-staff')));
      await tester.pumpAndSettle();
      expect(find.text('DEMO (Staff)'), findsOneWidget);
      expect(find.byKey(const Key('home-inbox')), findsOneWidget);
      expect(find.byKey(const Key('home-health')), findsOneWidget);
      expect(find.byKey(const Key('home-team')), findsNothing);
    },
  );

  testWidgets(
    'AC2 & AC3: reply and callback mark-done mutate local fixtures and reset restores them',
    (tester) async {
      await tester.pumpWidget(_buildOfflineApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('demo-enter-owner')));
      await tester.pumpAndSettle();

      // Open InboxScreen.
      await tester.tap(find.byKey(const Key('home-inbox')));
      await tester.pumpAndSettle();

      // Mark callback 'demo-cb-1' (Rina (Demo)) done.
      final markDoneBtn = find.byKey(const Key('callback-done-demo-cb-1'));
      expect(markDoneBtn, findsOneWidget);
      await tester.tap(markDoneBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('callback-done-demo-cb-1')), findsNothing);
      // Dismiss the mark-done SnackBar so it doesn't cover the composer bar.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Open conversation 'demo-conv-1' and send a reply.
      await tester.tap(find.text('Pengunjung Contoh 1'));
      await tester.pumpAndSettle();
      expect(find.text('Halo, apakah Kopi Susu Contoh tersedia hari ini?'), findsOneWidget);

      const replyText = 'Halo, Kopi Susu Contoh tersedia!';
      await tester.enterText(find.byKey(const Key('composer')), replyText);
      await tester.pump();
      await tester.tap(find.byKey(const Key('send')));
      await tester.pumpAndSettle();
      expect(find.text(replyText), findsOneWidget);

      // Return to HomeScreen and reset demo fixtures.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('demo-reset')));
      await tester.pumpAndSettle();

      // Re-open InboxScreen and verify initial fixtures are restored.
      await tester.tap(find.byKey(const Key('home-inbox')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('callback-done-demo-cb-1')), findsOneWidget);

      await tester.tap(find.text('Pengunjung Contoh 1'));
      await tester.pumpAndSettle();
      expect(find.text(replyText), findsNothing);
    },
  );

  test('AC3: demo controller reset when inactive is a safe no-op and isolates stores', () {
    final controller = DemoSessionController();
    expect(controller.state, isNull);
    controller.reset();
    expect(controller.state, isNull);

    controller.enter(DemoRole.owner);
    final firstStore = controller.state!.store;
    expect(controller.state!.userId, kDemoOwnerUserId);

    controller.reset();
    expect(controller.state!.store, isNot(same(firstStore)));
    expect(controller.state!.role, DemoRole.owner);

    controller.exit();
    expect(controller.state, isNull);
  });
}
