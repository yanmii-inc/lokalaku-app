// TASK-MOB-013: callback routing, Rust callback API mapping, and phone
// validation helpers.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lokalaku/data/callback_repository.dart';
import 'package:lokalaku/services/push_router.dart';
import 'package:lokalaku/services/rust_api_client.dart';

class _FakeHttp extends http.BaseClient {
  Map<String, dynamic> response = const {};
  final List<http.BaseRequest> requests = [];
  final List<Map<String, dynamic>> bodies = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    if (request is http.Request && request.body.isNotEmpty) {
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
    }
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(jsonEncode(response))),
      200,
      headers: {'content-type': 'application/json'},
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

    test('chat pushes stay unrouted and incomplete pushes are ignored', () {
      expect(AppPush.fromData({'type': 'chat_realert', 'conversation_id': 'c1'}), isNull);
      expect(AppPush.fromData({'type': 'callback_realert'}), isNull);
    });
  });

  group('phone helpers', () {
    test(
      'phoneDigits keeps 0-9 only',
      () => expect(phoneDigits('+62 (811) 234-5678'), '628112345678'),
    );
    test('isValidContactNumber bounds', () {
      expect(isValidContactNumber('+62 811 234 5678'), isTrue);
      expect(isValidContactNumber('0811-2345-678'), isTrue);
      expect(isValidContactNumber('081'), isFalse);
      expect(isValidContactNumber('1' * 21), isFalse);
      expect(isValidContactNumber('0811a23456'), isFalse);
    });
  });

  group('RustCallbackRepository', () {
    late _FakeHttp fake;
    late RustCallbackRepository repo;

    setUp(() {
      fake = _FakeHttp();
      repo = RustCallbackRepository(RustApiClient(baseUrl: 'https://api.test', client: fake));
    });

    test('callbacks maps the endpoint envelope', () async {
      fake.response = {
        'callbacks': [cbFixture().toJsonForTest()],
      };
      final result = await repo.callbacks('biz-1');
      expect(result.single.id, 'cb-1');
      expect(fake.requests.single.url.path, '/businesses/biz-1/callbacks');
    });

    test('markDone sends the caller id to the action endpoint', () async {
      await repo.markDone(callbackId: 'cb-9', userId: 'user-9');
      expect(fake.requests.single.url.path, '/callbacks/cb-9/complete');
      expect(fake.bodies.single, {'user_id': 'user-9'});
    });

    test('contact settings maps and writes the owned endpoint contract', () async {
      fake.response = {
        'whatsapp': '+62 811',
        'contact_phone': '0812345',
        'whatsapp_enabled': true,
        'tel_enabled': false,
        'whatsapp_prefill': 'Halo',
      };
      final loaded = await repo.loadContactSettings('biz-1');
      expect(loaded.whatsappEnabled, isTrue);
      await repo.saveContactSettings('biz-1', loaded);
      expect(fake.bodies.last['whatsapp_prefill'], 'Halo');
    });
  });

  group('callbacksProvider', () {
    test('a matching callback push invalidates the list', () async {
      final fakeRepo = _FakeCallbackRepository(existing: [cbFixture()]);
      final container = ProviderContainer(
        overrides: [callbackRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);
      final sub = container.listen(callbacksProvider('biz-1'), (_, __) {});
      addTearDown(sub.close);
      await container.read(callbacksProvider('biz-1').future);
      final bus = container.read(callbackPushBusProvider);
      bus.add(
        const CallbackPush(kind: CallbackPushKind.realert, callbackId: 'cb-1', businessId: 'biz-1'),
      );
      await pumpEventQueue();
      expect(fakeRepo.listCalls, greaterThanOrEqualTo(2));
    });
  });
}

extension on Callback {
  Map<String, dynamic> toJsonForTest() => {
    'id': id,
    'business_id': businessId,
    'name': name,
    'phone': phone,
    'status': status,
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
  };
}

class _FakeCallbackRepository implements CallbackRepository {
  _FakeCallbackRepository({this.existing = const []});
  final List<Callback> existing;
  int listCalls = 0;
  @override
  Future<List<Callback>> callbacks(String businessId) async {
    listCalls++;
    return existing;
  }

  @override
  Future<void> markDone({required String callbackId, required String userId}) async {}
  @override
  Future<ContactSettings> loadContactSettings(String businessId) async => const ContactSettings();
  @override
  Future<void> saveContactSettings(String businessId, ContactSettings settings) async {}
}
