// On-duty tests (TASK-MOB-012 AC3): the optimistic switch with failure
// rollback, the persistent-notification monitor wiring, and the repository
// contract — a signed-out member stays local (no HTTP), and the write
// touches the on_duty column only.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/services/on_duty_service_monitor.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

Future<void> pumpToggle(
  WidgetTester tester, {
  required FakeTeamRepository team,
  FakeOnDutyServiceMonitor? monitor,
}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      teamRepositoryProvider.overrideWithValue(team),
      onDutyServiceMonitorProvider.overrideWithValue(
        monitor ?? FakeOnDutyServiceMonitor(),
      ),
    ],
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: OnDutyToggle(businessId: 'biz-1')),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  _repoContract();

  group('OnDutyToggle widget (TASK-MOB-012 AC3)', () {
    testWidgets('renders the switch with the localized label',
        (tester) async {
      final monitor = FakeOnDutyServiceMonitor();
      await pumpToggle(
        tester,
        team: FakeTeamRepository(onDuty: false),
        monitor: monitor,
      );

      expect(find.byKey(const Key('home-on-duty')), findsOneWidget);
      expect(find.text("I'm ready to take calls"), findsOneWidget);
      final sw = tester.widget<SwitchListTile>(
        find.byKey(const Key('home-on-duty')),
      );
      expect(sw.value, isFalse);
      // Off duty: the notification monitor stays quiet.
      expect(monitor.starts, isEmpty);
    });

    testWidgets('renders nothing on provider error', (tester) async {
      // No teamRepositoryProvider override → Supabase.instance throws →
      // the provider errors → the toggle must vanish from the home hub.
      await tester.pumpWidget(const ProviderScope(
        child: MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: OnDutyToggle(businessId: 'biz-1')),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-on-duty')), findsNothing);
      expect(find.text("I'm ready to take calls"), findsNothing);
    });

    testWidgets('already on duty: notification starts with the app',
        (tester) async {
      final monitor = FakeOnDutyServiceMonitor();
      await pumpToggle(
        tester,
        team: FakeTeamRepository(onDuty: true),
        monitor: monitor,
      );

      final sw = tester.widget<SwitchListTile>(
        find.byKey(const Key('home-on-duty')),
      );
      expect(sw.value, isTrue);
      // The persistent notification exists without a fresh tap.
      expect(monitor.starts, hasLength(1));
    });

    testWidgets('optimistic: switch flips before the server answers, then '
        'the monitor starts', (tester) async {
      final monitor = FakeOnDutyServiceMonitor();
      final team = FakeTeamRepository(onDuty: false);
      final gate = Completer<void>();
      team.onDutyGate = gate;
      await pumpToggle(tester, team: team, monitor: monitor);

      await tester.tap(find.byKey(const Key('home-on-duty')));
      // No settle: only the optimistic rebuild.
      await tester.pump();
      final sw = tester.widget<SwitchListTile>(
        find.byKey(const Key('home-on-duty')),
      );
      expect(sw.value, isTrue); // optimistic, server has not answered
      expect(monitor.starts, isEmpty);
      expect(team.onDutyWrites, isEmpty);

      // The server write lands.
      gate.complete();
      await tester.pumpAndSettle();

      expect(team.onDutyWrites, [true]);
      expect(monitor.starts, hasLength(1));
      expect(monitor.stops, 0);
      // Still on after the authoritative refetch.
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('home-on-duty'))).value,
        isTrue,
      );
    });

    testWidgets('failure: switch rolls back and a snack says so',
        (tester) async {
      final monitor = FakeOnDutyServiceMonitor();
      final team = FakeTeamRepository(onDuty: false)..onDutyError = true;
      final gate = Completer<void>();
      team.onDutyGate = gate;
      await pumpToggle(tester, team: team, monitor: monitor);

      await tester.tap(find.byKey(const Key('home-on-duty')));
      await tester.pump();
      // Optimistically on while the write is in flight.
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('home-on-duty'))).value,
        isTrue,
      );

      gate.complete();
      await tester.pumpAndSettle();

      // Rolled back to the server state.
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('home-on-duty'))).value,
        isFalse,
      );
      expect(team.onDutyWrites, isEmpty);
      expect(monitor.starts, isEmpty);
      expect(find.text("Couldn't update your on-duty status. Try again."),
          findsOneWidget);
    });

    testWidgets('toggling off stops the notification', (tester) async {
      final monitor = FakeOnDutyServiceMonitor();
      final team = FakeTeamRepository(onDuty: true);
      await pumpToggle(tester, team: team, monitor: monitor);

      await tester.tap(find.byKey(const Key('home-on-duty')));
      await tester.pumpAndSettle();

      expect(team.onDutyWrites, [false]);
      // The initial-load start plus the write path's stop.
      expect(monitor.starts, hasLength(1));
      expect(monitor.stops, 1);
      expect(
        tester.widget<SwitchListTile>(find.byKey(const Key('home-on-duty'))).value,
        isFalse,
      );
    });
  });
}

// ===== Repository contract (fake HTTP client) =====

/// Records every request; serves business_members GETs with [memberRows].
class _FakeHttp extends http.BaseClient {
  List<Map<String, dynamic>> memberRows = [];
  final List<http.BaseRequest> requests = [];
  final List<String> bodies = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    if (request is http.Request) bodies.add(request.body);
    if (request.method == 'GET' &&
        request.url.path.endsWith('/business_members')) {
      return _json(request, 200, jsonEncode(memberRows));
    }
    // Updates answer 204 No Content.
    return http.StreamedResponse(
      const Stream<List<int>>.empty(),
      204,
      headers: {'content-length': '0'},
      request: request,
    );
  }

  Future<http.StreamedResponse> _json(
    http.BaseRequest request,
    int status,
    String body,
  ) async {
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

void _repoContract() {
  final http = _FakeHttp();
  final client = SupabaseClient('https://example.supabase.co', 'anon',
      httpClient: http);

  test('myOnDuty without a session reads nothing and returns false',
      () async {
    final on = await SupabaseTeamRepository(client).myOnDuty('biz-1');
    expect(on, isFalse);
    expect(http.requests, isEmpty); // stayed local, no HTTP
  });

  test('setOnDuty without a session refuses to write', () async {
    expect(
      () => SupabaseTeamRepository(client).setOnDuty('biz-1', true),
      throwsStateError,
    );
    expect(http.requests, isEmpty); // stayed local, no HTTP
  });
}
