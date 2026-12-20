// TASK-MOB-051 Counterline Calls screen tests: mobile log, search, filters,
// per-row call action, availability toggle, desktop split pane with selection
// and summary/history/counter-note detail, actions, empty/error paths and DB
// row mapping.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/auth/auth_providers.dart';
import 'package:lokalaku/data/call_log_models.dart';
import 'package:lokalaku/data/call_log_repository.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/demo/demo_fixtures.dart';
import 'package:lokalaku/design_system/design_system.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/calls_view.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';

import 'fakes.dart';

final _now = DateTime(2026, 12, 18, 18);

List<CallLogEntry> _demoEntries() => DemoFixtureStore.at(DateTime(2026, 12, 18, 18)).callLog;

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

Future<
  ({
    FakeCallLogRepository calls,
    FakeTeamRepository team,
    FakeOnDutyServiceMonitor monitor,
    List<CallLogEntry> openedCalls,
    List<CallLogEntry> openedChats,
  })
>
_pumpCalls(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  List<CallLogEntry>? entries,
  Object? loadError,
  bool onDuty = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await _loadBundledFonts(tester);

  final calls = FakeCallLogRepository(entries: entries ?? _demoEntries(), loadError: loadError);
  final team = FakeTeamRepository(onDuty: onDuty);
  final monitor = FakeOnDutyServiceMonitor();
  final openedCalls = <CallLogEntry>[];
  final openedChats = <CallLogEntry>[];

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        callLogRepositoryProvider.overrideWithValue(calls),
        callLogNowProvider.overrideWithValue(() => _now),
        teamRepositoryProvider.overrideWithValue(team),
        onDutyServiceMonitorProvider.overrideWithValue(monitor),
        authUidProvider.overrideWithValue('user-1'),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CallsView(
            businessId: 'biz-1',
            onOpenOnCall: openedCalls.add,
            onOpenChat: openedChats.add,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (
    calls: calls,
    team: team,
    monitor: monitor,
    openedCalls: openedCalls,
    openedChats: openedChats,
  );
}

void main() {
  test('duration, day labels and row mappers are deterministic', () {
    expect(formatCallDuration(const Duration(minutes: 4, seconds: 18)), '04:18');
    expect(formatCallDuration(const Duration(minutes: 6, seconds: 12)), '06:12');
    expect(callInitials('Jordan Kim'), 'JK');
    expect(callInitials('  '), '?');

    final entry = CallLogEntry.fromDbRow({
      'id': 'call-1',
      'visitor_id': 'vis-1',
      'requested_at': '2026-12-18T03:31:00Z',
      'answered_at': null,
      'ended_at': '2026-12-18T03:31:30Z',
      'outcome': 'missed',
      'visitor': {'id': 'vis-1', 'name': 'Jordan Kim', 'contact': ''},
    });
    expect(entry.name, 'Jordan Kim');
    expect(entry.missed, isTrue);
    expect(entry.verified, isFalse);
    expect(entry.duration, Duration.zero);
    expect(entry.effectiveHistory.single.kind, CallHistoryKind.missedIncoming);

    final connected = CallLogEntry.fromDbRow({
      'id': 'call-2',
      'visitor_id': 'vis-2',
      'requested_at': '2026-12-18T02:00:00Z',
      'answered_at': '2026-12-18T02:00:10Z',
      'ended_at': '2026-12-18T02:02:55Z',
      'outcome': 'connected',
      'visitor': {'id': 'vis-2', 'name': 'Daniel Park', 'contact': '+62 811'},
    });
    expect(connected.missed, isFalse);
    expect(connected.verified, isTrue);
    expect(connected.duration, const Duration(minutes: 2, seconds: 45));
  });

  testWidgets('mobile renders header, filters and the 7-row call log', (tester) async {
    await _pumpCalls(tester);

    expect(find.byKey(const Key('calls-header')), findsOneWidget);
    expect(find.text('Counter availability'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Calls'), findsOneWidget);
    expect(find.byKey(const Key('calls-count-badge')), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Incoming, outgoing, and missed calls'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Missed (2)'), findsOneWidget);
    expect(find.text('Incoming'), findsOneWidget);
    expect(find.text('Outgoing'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);

    expect(find.byKey(const Key('call-row-demo-call-1')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-7')), findsOneWidget);
    expect(find.text('Daniel Park'), findsNWidgets(2));
    expect(find.text('Incoming · Today, 10:42 AM · 04:18'), findsOneWidget);
    expect(find.text('Missed · Today, 10:31 AM'), findsOneWidget);
    expect(find.text('Outgoing · Today, 9:54 AM · 02:45'), findsOneWidget);
    expect(find.text('Missed · Yesterday, 4:18 PM'), findsOneWidget);
    expect(find.text('Incoming · Yesterday, 2:05 PM · 06:12'), findsOneWidget);
    expect(find.text('Outgoing · Yesterday, 11:20 AM · 01:36'), findsOneWidget);
    expect(find.text('Outgoing · Mon, 3:40 PM · 03:04'), findsOneWidget);
  });

  testWidgets('mobile row call action invokes onOpenOnCall with the entry', (tester) async {
    final result = await _pumpCalls(tester);

    await tester.tap(find.byKey(const Key('call-row-action-demo-call-2')));
    await tester.pump();

    expect(result.openedCalls, hasLength(1));
    expect(result.openedCalls.single.id, 'demo-call-2');
    expect(result.openedCalls.single.name, 'Jordan Kim');
    expect(result.openedCalls.single.verified, isFalse);
    expect(result.openedCalls.single.topic, 'Walk-in hinge repair');
  });

  testWidgets('mobile search and direction filters narrow the log', (tester) async {
    await _pumpCalls(tester);

    await tester.enterText(find.byKey(const Key('calls-search-field')), 'elena');
    await tester.pump();
    expect(find.byKey(const Key('call-row-demo-call-4')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-1')), findsNothing);
    expect(find.text('Daniel Park'), findsNothing);

    await tester.enterText(find.byKey(const Key('calls-search-field')), 'nobody');
    await tester.pump();
    expect(find.text('No calls found'), findsOneWidget);
    expect(find.text('Try another name or filter.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('calls-search-field')), '');
    await tester.pump();

    await tester.tap(find.byKey(const Key('calls-filter-missed')));
    await tester.pump();
    expect(find.byKey(const Key('call-row-demo-call-2')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-4')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-1')), findsNothing);

    await tester.tap(find.byKey(const Key('calls-filter-incoming')));
    await tester.pump();
    expect(find.byKey(const Key('call-row-demo-call-1')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-5')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-2')), findsNothing);

    await tester.tap(find.byKey(const Key('calls-filter-outgoing')));
    await tester.pump();
    expect(find.byKey(const Key('call-row-demo-call-3')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-6')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-7')), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-1')), findsNothing);
  });

  testWidgets('mobile availability toggle writes on-duty state and monitor', (tester) async {
    final result = await _pumpCalls(tester, onDuty: true);

    await tester.tap(find.byKey(const Key('calls-availability-toggle')));
    await tester.pumpAndSettle();

    expect(result.team.onDutyWrites, [false]);
    expect(result.monitor.stops, 1);
  });

  testWidgets('mobile shows empty state when there are no calls', (tester) async {
    await _pumpCalls(tester, entries: const []);

    expect(find.text('No calls yet'), findsOneWidget);
    expect(find.text('Incoming, outgoing, and missed calls will appear here.'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('mobile load error offers retry and recovers', (tester) async {
    final result = await _pumpCalls(tester, loadError: Exception('offline'));

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text("Couldn't load the call log. Try again."), findsOneWidget);

    result.calls.loadError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('call-row-demo-call-1')), findsOneWidget);
    expect(result.calls.listCalls, greaterThanOrEqualTo(2));
  });

  testWidgets('desktop defaults to Jordan Kim and renders summary, metrics and cards', (
    tester,
  ) async {
    await _pumpCalls(tester, size: const Size(1204, 1024));

    expect(find.byKey(const Key('calls-header')), findsOneWidget);
    expect(find.text('Incoming, outgoing & missed calls'), findsOneWidget);
    expect(find.byKey(const Key('call-row-demo-call-2')), findsOneWidget);

    // Desktop log uses compact sublines and date/time trailing labels.
    expect(find.text('Incoming · 04:18'), findsOneWidget);
    expect(find.text('Missed call'), findsOneWidget);
    expect(find.text('Missed call · 4:18 PM'), findsOneWidget);
    expect(find.text('Outgoing · 03:04'), findsOneWidget);
    expect(find.text('Yesterday'), findsNWidgets(3));
    expect(find.text('Mon'), findsOneWidget);

    expect(find.byKey(const Key('call-summary-card')), findsOneWidget);
    expect(find.text('Jordan Kim'), findsNWidgets(2)); // list row + detail heading
    expect(find.text('Missed Call'), findsOneWidget);
    expect(find.text('Unverified visitor · Walk-in hinge repair · 0.3 mi'), findsOneWidget);
    expect(find.text('Today · 10:31 AM'), findsOneWidget);

    expect(find.text('Direction'), findsOneWidget);
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Ring Time'), findsOneWidget);
    expect(find.text('10:31 AM'), findsNWidgets(3));
    expect(find.text('Audio Quality'), findsOneWidget);
    expect(find.text('Unanswered'), findsOneWidget);

    expect(find.text('Call History with Jordan Kim'), findsOneWidget);
    expect(find.text('2 calls'), findsOneWidget);
    expect(find.text('Missed incoming call'), findsOneWidget);
    expect(find.text('Counterline HD Voice · Unanswered'), findsOneWidget);
    expect(find.text('Followed up in chat'), findsOneWidget);
    expect(find.text('Sent hinge photo &\nFrame_Warranty.pdf'), findsWidgets);
    expect(find.text('10:39 AM'), findsOneWidget);

    expect(find.text('Counter Note'), findsOneWidget);
    expect(find.text('Walk-in'), findsOneWidget);
    expect(find.text('Reason for Call'), findsOneWidget);
    expect(
      find.text(
        'Loose left temple hinge screw on tortoiseshell frames. '
        'Already walking over from 412 Cedar St (5 min walk).',
      ),
      findsOneWidget,
    );
  });

  testWidgets('desktop row selection updates detail and actions fire', (tester) async {
    final result = await _pumpCalls(tester, size: const Size(1204, 1024));

    await tester.tap(find.byKey(const Key('call-row-demo-call-1')));
    await tester.pump();

    expect(find.text('Call History with Daniel Park'), findsOneWidget);
    expect(find.text('Incoming Call'), findsOneWidget);
    expect(find.text('Verified customer · Progressive lens pickup · 0.4 mi'), findsOneWidget);
    expect(find.text('HD Voice'), findsOneWidget);
    expect(find.text('Counter'), findsOneWidget);
    expect(find.text('Prescription on file · Ready for pickup at counter.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('call-detail-open-chat')));
    await tester.pump();
    expect(result.openedChats.single.id, 'demo-call-1');

    await tester.tap(find.byKey(const Key('call-detail-call-back')));
    await tester.pump();
    expect(result.openedCalls.single.id, 'demo-call-1');
    expect(result.openedCalls.single.name, 'Daniel Park');

    // Filtering away the current selection falls back to the first match.
    await tester.tap(find.byKey(const Key('calls-filter-outgoing')));
    await tester.pump();
    expect(find.text('Call History with Marcus Vance'), findsOneWidget);
  });

  testWidgets('desktop shows select prompt when nothing matches', (tester) async {
    await _pumpCalls(tester, size: const Size(1204, 1024));

    await tester.enterText(find.byKey(const Key('calls-search-field')), 'zzz');
    await tester.pump();

    expect(find.text('Select a call to see details.'), findsOneWidget);
    expect(find.text('Call summary, history, and counter notes show up here.'), findsOneWidget);
  });

  testWidgets('wide desktop constrains detail cards to maxWidth 880', (tester) async {
    await _pumpCalls(tester, size: const Size(1600, 1024));

    final summaryBox = tester.getSize(
      find
          .descendant(of: find.byKey(const Key('calls-detail-pane')), matching: find.byType(Column))
          .first,
    );
    expect(summaryBox.width, lessThanOrEqualTo(880));
  });
}
