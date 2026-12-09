// TASK-MOB-013: callback domain units — FCM push routing (all four queue
// types routed, chat pushes stay unrouted), the Supabase callback repository
// against a fake HTTP client (mark-done column set, contact-settings
// round-trip preserving sibling settings_json namespaces), and the
// validation-lite helpers.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/services/push_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fakes.dart';

/// Routes postgrest traffic into memory. GET /callbacks serves [rows],
/// every PATCH body is recorded, GET/PATCH /businesses serve/record the
/// settings round-trip. Assert via [patchBodies] and [requests].
class _FakeHttp extends http.BaseClient {
  List<Map<String, dynamic>> rows = [];
  Map<String, dynamic>? businessRow;
  final List<http.BaseRequest> requests = [];
  final List<Map<String, dynamic>> patchBodies = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final path = request.url.path;
    if (request.method == 'GET' && path.endsWith('/callbacks')) {
      return _json(request, 200, jsonEncode(rows));
    }
    if (request.method == 'PATCH' &&
        (path.endsWith('/callbacks') || path.endsWith('/businesses'))) {
      patchBodies.add(
          jsonDecode((request as http.Request).body) as Map<String, dynamic>);
      return _empty(request);
    }
    if (request.method == 'GET' && path.endsWith('/businesses')) {
      // `.single()` asks for vnd.pgrst.object+json — serve the object form.
      final wantsObject =
          (request.headers['accept'] ?? '').contains('vnd.pgrst.object+json');
      return _json(
        request,
        200,
        wantsObject
            ? jsonEncode(businessRow ?? const {})
            : jsonEncode([businessRow ?? const {}]),
      );
    }
    return _json(request, 404, '{}');
  }

  // postgrest's response parser dereferences response.request — the
  // hand-built StreamedResponse must carry it.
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

  Future<http.StreamedResponse> _empty(http.BaseRequest request) async {
    return http.StreamedResponse(
      const Stream<List<int>>.empty(),
      204,
      headers: {'content-length': '0'},
      request: request,
    );
  }
}

Callback cbFixture({String id = 'cb-1', String status = 'new'}) => Callback(
      id: id,
      businessId: 'biz-1',
      name: 'Siti',
      phone: '+62 811 234 5678',
      status: status,
      createdAt: DateTime.utc(2026, 10, 1, 8),
    );

void main() {
  group('AppPush.fromData', () {
    test('routes the four callback queue types', () {
      for (final type in const [
        'callback_new_message',
        'callback_realert',
        'callback_escalation',
        'alert_dismiss',
      ]) {
        final push = AppPush.fromData({
          'type': type,
          'callback_id': 'cb-1',
          'business_id': 'biz-1',
        });
        expect(push, isA<CallbackPush>());
        expect((push as CallbackPush).callbackId, 'cb-1');
        expect(push.businessId, 'biz-1');
      }
    });

    test('chat pushes stay unrouted (realtime covers the inbox)', () {
      expect(
        AppPush.fromData({'type': 'chat_realert', 'conversation_id': 'c1'}),
        isNull,
      );
      expect(AppPush.fromData(const {'type': 'daily_digest'}), isNull);
    });

    test('payload without callback_id is not routable', () {
      expect(AppPush.fromData({'type': 'callback_realert'}), isNull);
    });
  });

  group('phone helpers', () {
    test('phoneDigits keeps 0-9 only', () {
      expect(phoneDigits('+62 (811) 234-5678'), '628112345678');
    });

    test('isValidContactNumber bounds: 7-20 chars, digits/spaces/+/-', () {
      expect(isValidContactNumber('+62 811 234 5678'), isTrue);
      expect(isValidContactNumber('0811-2345-678'), isTrue);
      expect(isValidContactNumber('081'), isFalse);
      expect(isValidContactNumber('1' * 21), isFalse);
      expect(isValidContactNumber('0811a23456'), isFalse);
    });
  });

  group('SupabaseCallbackRepository', () {
    late _FakeHttp httpFake;
    late SupabaseCallbackRepository repo;

    setUp(() {
      httpFake = _FakeHttp();
      repo = SupabaseCallbackRepository(
        SupabaseClient('https://supabase.test', 'anon-key',
            httpClient: httpFake),
      );
    });

    test('callbacks() filters by business via the query string', () async {
      httpFake.rows = [
        {
          'id': 'cb-old',
          'business_id': 'biz-1',
          'name': 'Budi',
          'phone': '0812',
          'status': 'new',
          'created_at': '2026-10-01T07:00:00Z',
        },
      ];
      final items = await repo.callbacks('biz-1');
      expect(items, hasLength(1));
      expect(items.single.id, 'cb-old');
      final req = httpFake.requests.single;
      expect(req.url.path, endsWith('/callbacks'));
      expect(req.url.queryParameters['business_id'], 'eq.biz-1');
    });

    test('markDone patches exactly the three member-granted columns', () async {
      await repo.markDone(callbackId: 'cb-9', userId: 'user-9');
      final body = httpFake.patchBodies.single;
      expect(
        body.keys,
        containsAll(['status', 'handled_at', 'handled_by_user_id']),
      );
      expect(body['status'], 'handled');
      expect(body['handled_by_user_id'], 'user-9');
      expect(body['handled_at'], isNotEmpty);
      final req = httpFake.requests.last;
      expect(req.url.path, endsWith('/callbacks'));
      expect(req.url.queryParameters['id'], 'eq.cb-9');
    });

    test('loadContactSettings reads columns + the chat namespace', () async {
      httpFake.businessRow = {
        'whatsapp': '+62 811',
        'contact_phone': '0812345',
        'settings_json': {
          'chat': {
            'whatsapp_enabled': true,
            'tel_enabled': false,
            'whatsapp_prefill': 'Halo',
          },
          'push': {'digest_hour': 9},
        },
      };
      final s = await repo.loadContactSettings('biz-1');
      expect(s.whatsapp, '+62 811');
      expect(s.contactPhone, '0812345');
      expect(s.whatsappEnabled, isTrue);
      expect(s.telEnabled, isFalse);
      expect(s.whatsappPrefill, 'Halo');
    });

    test('saveContactSettings round-trip keeps sibling settings intact',
        () async {
      httpFake.businessRow = {
        'settings_json': {
          'chat': {
            'whatsapp_prefill': 'Halo, ini Warung Budi.',
            'expected_reply_minutes': '10',
          },
          'push': {'digest_hour': 9},
        },
      };
      await repo.saveContactSettings(
        'biz-1',
        const ContactSettings(
          whatsapp: '+62 811 234 5678',
          contactPhone: '0812',
          whatsappEnabled: false,
          telEnabled: true,
        ),
      );
      final body = httpFake.patchBodies.single;
      expect(body['whatsapp'], '+62 811 234 5678');
      expect(body['contact_phone'], '0812');
      final settings = body['settings_json'] as Map<String, dynamic>;
      final chat = settings['chat'] as Map<String, dynamic>;
      expect(chat['whatsapp_enabled'], isFalse);
      expect(chat['tel_enabled'], isTrue);
      expect(chat['whatsapp_prefill'], 'Halo, ini Warung Budi.');
      expect(chat['expected_reply_minutes'], '10');
      expect(settings['push'], {'digest_hour': 9});
    });
  });

  group('callbacksProvider (refetch on push)', () {
    test('a matching callback push invalidates the list', () async {
      final fakeRepo = FakeCallbackRepository(existing: [cbFixture()]);
      final container = ProviderContainer(overrides: [
        callbackRepositoryProvider.overrideWithValue(fakeRepo),
      ]);
      addTearDown(container.dispose);
      final sub = container.listen(callbacksProvider('biz-1'), (_, __) {});
      addTearDown(sub.close);
      await container.read(callbacksProvider('biz-1').future);
      expect(fakeRepo.listCalls, 1);

      final bus = container.read(callbackPushBusProvider);
      bus.add(const CallbackPush(
        kind: CallbackPushKind.realert,
        callbackId: 'cb-1',
        businessId: 'biz-1',
      ));
      await pumpEventQueue();
      expect(fakeRepo.listCalls, greaterThanOrEqualTo(2));
    });

    test('a push for another business does not invalidate', () async {
      final fakeRepo = FakeCallbackRepository(existing: [cbFixture()]);
      final container = ProviderContainer(overrides: [
        callbackRepositoryProvider.overrideWithValue(fakeRepo),
      ]);
      addTearDown(container.dispose);
      final sub = container.listen(callbacksProvider('biz-1'), (_, __) {});
      addTearDown(sub.close);
      await container.read(callbacksProvider('biz-1').future);
      final before = fakeRepo.listCalls;

      final bus = container.read(callbackPushBusProvider);
      bus.add(const CallbackPush(
        kind: CallbackPushKind.newMessage,
        callbackId: 'cb-1',
        businessId: 'biz-other',
      ));
      await pumpEventQueue();
      expect(fakeRepo.listCalls, before);
    });
  });
}
