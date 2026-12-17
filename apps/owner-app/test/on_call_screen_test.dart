// TASK-MOB-050 Counterline On-Call UI tests: incoming call, active call
// (timer, mute/speaker/hold, end), chat routing, ended/declined/failed error
// states, reduced motion, touch targets, light/dark themes, and the M003
// feature-flag + device gate.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/features/calls/on_call_screen.dart';
import 'package:lokalaku/features/calls/voice_call_controller.dart';
import 'package:lokalaku/features/calls/voice_call_gate.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';

VoiceCallSession _session({bool verified = true}) => VoiceCallSession(
  id: 'call-1',
  businessId: 'biz-1',
  businessName: 'Cedar St. Optical',
  visitorId: 'visitor-1',
  visitorName: 'Daniel Park',
  visitorVerified: verified,
  topic: 'Progressive lens pickup',
  visits: 6,
  counterNote: 'Rx on file · Ready at counter',
  queueCount: 2,
  nextCaller: const VoiceCallNext(
    visitorId: 'visitor-2',
    visitorName: 'Marcus Vance',
    verified: true,
    topic: 'Nose pad swap',
    visits: 4,
    waitingSeconds: 60,
  ),
);

Future<void> _pump(
  WidgetTester tester,
  ProviderContainer container, {
  ThemeData? theme,
  bool disableAnimations = false,
  VoidCallback? onOpenChat,
}) async {
  tester.view.physicalSize = const Size(390, 884);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
        home: OnCallScreen(onOpenChat: onOpenChat),
      ),
    ),
  );
  await tester.pump();
}

bool _hasTabularFigures(TextStyle? style) =>
    style?.fontFeatures?.any((f) => f.feature == 'tnum') ?? false;

void main() {
  testWidgets('incoming call shows avatar, verified badge, Fraunces name and mono status', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(voiceCallControllerProvider.notifier).startIncoming(_session());

    await _pump(tester, container);

    expect(find.byKey(const Key('on-call-screen')), findsOneWidget);
    expect(find.byKey(const Key('call-avatar')), findsOneWidget);
    expect(find.byKey(const Key('call-verified-badge')), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);

    final name = tester.widget<Text>(find.byKey(const Key('call-visitor-name')));
    expect(name.data, 'Daniel Park');
    expect(name.style?.fontFamily, AppTypography.displayFamily);

    // Incoming status uses Source Code Pro with tabular numerals, no timer.
    expect(find.byKey(const Key('call-timer')), findsNothing);
    final status = tester.widget<Text>(find.byKey(const Key('call-status')));
    expect(status.data, 'Incoming call');
    expect(status.style?.fontFamily, AppTypography.monoMd.fontFamily);
    expect(_hasTabularFigures(status.style), isTrue);

    expect(find.text('Progressive lens pickup · 6 visits'), findsOneWidget);
    expect(find.text('2 in line'), findsOneWidget);
    expect(find.byKey(const Key('call-counter-note')), findsOneWidget);
    expect(find.text('Rx on file · Ready at counter'), findsOneWidget);
    expect(find.byKey(const Key('call-next-card')), findsOneWidget);
    expect(find.text('Next: Marcus Vance'), findsOneWidget);
    expect(find.text('Nose pad swap · Waiting 1m'), findsOneWidget);

    expect(find.byKey(const Key('call-accept')), findsOneWidget);
    expect(find.byKey(const Key('call-decline')), findsOneWidget);
    expect(find.text('Accept Call'), findsOneWidget);
    expect(find.byKey(const Key('call-end')), findsNothing);
    expect(find.byKey(const Key('call-mute')), findsNothing);
  });

  testWidgets('unverified visitor shows the unverified badge', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(voiceCallControllerProvider.notifier).startIncoming(_session(verified: false));

    await _pump(tester, container);

    expect(find.byKey(const Key('call-verified-badge')), findsOneWidget);
    expect(find.text('Unverified'), findsOneWidget);
    expect(find.text('Unverified Visitor'), findsOneWidget);
    expect(find.byKey(const Key('call-avatar')), findsOneWidget);
  });

  testWidgets('active call runs a tabular timer, toggles controls and ends the call', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(_session());
    controller.accept();

    await _pump(tester, container);

    expect(find.text('00:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 134));
    expect(find.text('02:14'), findsOneWidget);

    final timer = tester.widget<Text>(find.byKey(const Key('call-timer')));
    expect(timer.style?.fontFamily, AppTypography.monoMd.fontFamily);
    expect(_hasTabularFigures(timer.style), isTrue);

    expect(find.byKey(const Key('call-mute')), findsOneWidget);
    expect(find.byKey(const Key('call-speaker')), findsOneWidget);
    expect(find.byKey(const Key('call-hold')), findsOneWidget);
    expect(find.byKey(const Key('call-chat')), findsOneWidget);
    expect(find.byKey(const Key('call-end')), findsOneWidget);
    expect(find.byKey(const Key('call-accept')), findsNothing);

    // Mute toggles state and swaps the mic glyph.
    expect(container.read(voiceCallControllerProvider)!.muted, isFalse);
    await tester.tap(find.byKey(const Key('call-mute')));
    await tester.pump();
    expect(container.read(voiceCallControllerProvider)!.muted, isTrue);
    final muteIcon = tester.widget<CounterlineIcon>(
      find.descendant(
        of: find.byKey(const Key('call-mute')),
        matching: find.byType(CounterlineIcon),
      ),
    );
    expect(muteIcon.icon, CounterlineIcons.micOff);

    // Speaker starts on and toggles off; hold toggles on.
    expect(find.byKey(const Key('call-speaker-circle')), findsOneWidget);
    await tester.tap(find.byKey(const Key('call-speaker')));
    await tester.pump();
    expect(container.read(voiceCallControllerProvider)!.speakerOn, isFalse);

    await tester.tap(find.byKey(const Key('call-hold')));
    await tester.pump();
    expect(container.read(voiceCallControllerProvider)!.held, isTrue);

    // End Call moves to the ended state and stops the timer.
    await tester.tap(find.byKey(const Key('call-end')));
    await tester.pump();
    final ended = container.read(voiceCallControllerProvider)!;
    expect(ended.phase, VoiceCallPhase.ended);
    expect(ended.outcome, VoiceCallOutcome.ended);
    expect(find.byKey(const Key('call-ended-state')), findsOneWidget);
    expect(find.text('Call ended'), findsOneWidget);
    expect(find.byKey(const Key('call-timer')), findsNothing);
    expect(find.byKey(const Key('call-end')), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('call-ended-state')), findsOneWidget);
  });

  testWidgets('chat control, notes and back-to-chat route via onOpenChat', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(_session());
    controller.accept();
    var chatTaps = 0;

    await _pump(tester, container, onOpenChat: () => chatTaps++);

    await tester.tap(find.byKey(const Key('call-chat')));
    await tester.pump();
    expect(chatTaps, 1);

    await tester.tap(find.byKey(const Key('call-notes')));
    await tester.pump();
    expect(chatTaps, 2);

    await tester.tap(find.byKey(const Key('call-minimize')));
    await tester.pump();
    expect(chatTaps, 3);

    await tester.tap(find.byKey(const Key('call-end')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('call-back-to-chat')));
    await tester.pump();
    expect(chatTaps, 4);
  });

  testWidgets('declined and failed calls show error states with back to chat', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(voiceCallControllerProvider.notifier);

    // Declined from incoming.
    controller.startIncoming(_session());
    await _pump(tester, container);
    await tester.tap(find.byKey(const Key('call-decline')));
    await tester.pump();
    expect(container.read(voiceCallControllerProvider)!.outcome, VoiceCallOutcome.declined);
    expect(find.byKey(const Key('call-ended-state')), findsOneWidget);
    expect(find.text('Call declined'), findsOneWidget);
    expect(find.text('The call was declined. Return to chat to help the visitor.'), findsOneWidget);
    expect(find.byKey(const Key('call-back-to-chat')), findsOneWidget);

    // Failed during an active call (e.g. mic denied / signaling lost).
    controller.startIncoming(_session());
    controller.accept();
    controller.fail('Microphone permission denied');
    await _pump(tester, container);
    expect(container.read(voiceCallControllerProvider)!.phase, VoiceCallPhase.failed);
    expect(find.byKey(const Key('call-failed-state')), findsOneWidget);
    expect(find.byKey(const Key('call-ended-state')), findsNothing);
    expect(find.text('Call failed'), findsOneWidget);
    expect(find.text('Microphone permission denied'), findsOneWidget);
    expect(find.byKey(const Key('call-back-to-chat')), findsOneWidget);
  });

  testWidgets('end and next brings the queued visitor to ringing', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(_session());
    controller.accept();

    await _pump(tester, container);
    await tester.tap(find.byKey(const Key('call-end-and-next')));
    await tester.pump();

    final next = container.read(voiceCallControllerProvider)!;
    expect(next.phase, VoiceCallPhase.incoming);
    expect(next.visitorName, 'Marcus Vance');
    expect(next.queueCount, 1);
    expect(find.text('Marcus Vance'), findsWidgets);
    expect(find.byKey(const Key('call-accept')), findsOneWidget);
    expect(find.byKey(const Key('call-end')), findsNothing);
  });

  testWidgets('controls meet touch targets and respect reduced motion', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(_session());
    controller.accept();

    await _pump(tester, container, disableAnimations: true);

    for (final id in [
      'call-mute',
      'call-speaker',
      'call-hold',
      'call-chat',
      'call-minimize',
      'call-notes',
    ]) {
      final size = tester.getSize(find.byKey(Key(id)));
      expect(size.width, greaterThanOrEqualTo(48), reason: '$id width');
      expect(size.height, greaterThanOrEqualTo(48), reason: '$id height');
    }
    final endSize = tester.getSize(find.byKey(const Key('call-end')));
    expect(endSize.height, greaterThanOrEqualTo(48));
    expect(endSize.width, greaterThanOrEqualTo(280));

    // Reduced motion collapses the control state animation to zero.
    final circle = tester.widget<AnimatedContainer>(find.byKey(const Key('call-mute-circle')));
    expect(circle.duration, Duration.zero);

    final bg = tester.widget<Container>(find.byKey(const Key('call-background')));
    final gradient = (bg.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors.first, AppTheme.light().colorScheme.primary);
    expect(gradient.colors.last, AppTheme.light().colorScheme.inverseSurface);
  });

  testWidgets('normal motion uses the Counterline state-change duration', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(_session());
    controller.accept();

    await _pump(tester, container);

    final circle = tester.widget<AnimatedContainer>(find.byKey(const Key('call-mute-circle')));
    expect(circle.duration, AppMotion.stateChange);
  });

  testWidgets('dark theme uses the dark Counterline call palette', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(voiceCallControllerProvider.notifier);
    controller.startIncoming(_session());
    controller.accept();

    await _pump(tester, container, theme: AppTheme.dark());

    expect(find.byKey(const Key('on-call-screen')), findsOneWidget);
    final bg = tester.widget<Container>(find.byKey(const Key('call-background')));
    final gradient = (bg.decoration! as BoxDecoration).gradient! as LinearGradient;
    final dark = AppTheme.dark().colorScheme;
    expect(gradient.colors.first, dark.primaryContainer);
    expect(gradient.colors.last, dark.surfaceContainerLowest);

    final name = tester.widget<Text>(find.byKey(const Key('call-visitor-name')));
    expect(name.style?.color, dark.onSurface);
    final timer = tester.widget<Text>(find.byKey(const Key('call-timer')));
    expect(timer.style?.color, dark.onSurface);
    expect(find.byKey(const Key('call-end')), findsOneWidget);
    expect(find.byKey(const Key('call-mute')), findsOneWidget);
  });

  test('voice calls require both the feature flag and the device gate', () async {
    Future<bool> enabled({required bool flag, required bool device}) async {
      final container = ProviderContainer(
        overrides: [
          configProvider.overrideWith(
            (ref) async => AppConfig.fromJson({
              'feature_flags': {'voice_calls': flag},
            }),
          ),
          voiceCallDeviceGateProvider.overrideWithValue(device),
        ],
      );
      addTearDown(container.dispose);
      await container.read(configProvider.future);
      return container.read(voiceCallsEnabledProvider);
    }

    expect(await enabled(flag: false, device: true), isFalse);
    expect(await enabled(flag: true, device: false), isFalse);
    expect(await enabled(flag: true, device: true), isTrue);
  });

  testWidgets('VoiceCallGate hides the entry until both gates are on', (tester) async {
    Future<void> pump({required bool flag, required bool device}) async {
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey('$flag-$device'),
          child: ProviderScope(
            overrides: [
              configProvider.overrideWith(
                (ref) async => AppConfig.fromJson({
                  'feature_flags': {'voice_calls': flag},
                }),
              ),
              voiceCallDeviceGateProvider.overrideWithValue(device),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const Scaffold(body: VoiceCallGate(child: Text('Call entry'))),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump(flag: false, device: true);
    expect(find.text('Call entry'), findsNothing);
    await pump(flag: true, device: false);
    expect(find.text('Call entry'), findsNothing);
    await pump(flag: true, device: true);
    expect(find.text('Call entry'), findsOneWidget);
  });
}
