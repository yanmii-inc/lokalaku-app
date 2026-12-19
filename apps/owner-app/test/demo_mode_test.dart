// Tests for TASK-MOB-015: fixture-backed owner & staff demo mode routed
// directly through the Counterline HomeScreen shell (no DemoShell).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/main.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/active_chat_view.dart';
import 'package:lokalaku/screens/waiting_line_view.dart';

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
  testWidgets('AC1: developer enters owner & staff demo offline and lands in Counterline shell', (
    tester,
  ) async {
    await tester.pumpWidget(_buildOfflineApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('demo-enter-owner')), findsOneWidget);
    expect(find.byKey(const Key('demo-enter-staff')), findsOneWidget);

    await tester.tap(find.byKey(const Key('demo-enter-owner')));
    await tester.pumpAndSettle();

    // Routes directly into Counterline Waiting Line (no DemoShell banner).
    expect(find.byKey(const Key('demo-banner')), findsNothing);
    expect(find.byType(WaitingLineView), findsOneWidget);
    expect(find.text('Antrean'), findsOneWidget);
    expect(find.text('Daniel Park'), findsWidgets);

    // Shop tab exposes owner tools + Reset/Exit demo.
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('demo-exit')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('shop-presence-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('demo-reset')), findsOneWidget);
    expect(find.byKey(const Key('demo-exit')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('demo-exit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('demo-exit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('demo-enter-owner')), findsOneWidget);

    // Staff demo mode hides owner tools in Shop.
    await tester.tap(find.byKey(const Key('demo-enter-staff')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('demo-exit')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('shop-presence-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byKey(const Key('demo-exit')), findsOneWidget);
  });

  testWidgets('AC2 & AC3: reply mutates local fixtures and reset restores them', (tester) async {
    await tester.pumpWidget(_buildOfflineApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('demo-enter-owner')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('queue-reply-demo-conv-1')));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveChatView), findsOneWidget);

    const replyText = 'Your progressive lenses are ready for pickup!';
    await tester.enterText(find.byKey(const Key('composer')), replyText);
    await tester.pump();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(find.text(replyText), findsOneWidget);

    // The mobile chat detail hides the bottom nav; return to the queue first.
    await tester.tap(find.byKey(const Key('chat-back-btn')));
    await tester.pumpAndSettle();

    // Reset demo fixtures via Shop tab.
    await tester.tap(find.byKey(const Key('shell-nav-shop')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('demo-reset')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('shop-presence-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.byKey(const Key('demo-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('demo-reset')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('queue-reply-demo-conv-1')));
    await tester.pumpAndSettle();
    expect(find.text(replyText), findsNothing);
  });
}
