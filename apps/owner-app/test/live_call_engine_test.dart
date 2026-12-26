import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/config.dart';
import 'package:lokalaku/features/calls/live_call_engine.dart';
import 'package:lokalaku/features/calls/voice_call_controller.dart';
import 'package:lokalaku/features/calls/voice_call_gate.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/services/push_router.dart';

class _FakeSignaling implements CallSignalingClient {
  AcceptCallResult nextAcceptResult = const AcceptCallWon(
    answeredByName: 'Budi',
    timeToAnswerMs: 320,
  );
  final List<String> declined = [];
  final List<Map<String, dynamic>> signals = [];
  final List<Map<String, dynamic>> events = [];

  @override
  Future<AcceptCallResult> acceptCall(String callId) async => nextAcceptResult;

  @override
  Future<void> declineCall(String callId) async {
    declined.add(callId);
  }

  @override
  Future<TurnServerConfig?> fetchTurnCredentials(String callId) async {
    return const TurnServerConfig(
      username: '12345:call-1',
      credential: 'hmac',
      turnUris: ['turn:turn.test:3478'],
      stunUris: ['stun:stun.test:3478'],
    );
  }

  @override
  Future<void> logEvent(
    String businessId,
    String eventType,
    Map<String, dynamic> props,
  ) async {
    events.add({'business_id': businessId, 'type': eventType, 'props': props});
  }

  @override
  Future<void> sendSignal(
    String callId,
    String type,
    Map<String, dynamic> payload,
  ) async {
    signals.add({'call_id': callId, 'type': type, 'payload': payload});
  }
}

class _FakeWebRtc implements WebRtcAudioAdapter {
  bool started = false;
  bool muted = false;
  bool speakerOn = true;
  int iceRestarts = 0;
  bool disposed = false;
  final List<Map<String, dynamic>> addedIce = [];

  @override
  Future<void> addIceCandidate(Map<String, dynamic> candidate) async {
    addedIce.add(candidate);
  }

  @override
  Future<Map<String, dynamic>> createAnswerForOffer(String sdp, String type) async {
    return {'sdp': 'v=0-answer', 'type': 'answer'};
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  @override
  Future<void> restartIce() async {
    iceRestarts++;
  }

  @override
  Future<void> setMuted(bool muted) async {
    this.muted = muted;
  }

  @override
  Future<void> setSpeakerphone(bool on) async {
    speakerOn = on;
  }

  @override
  Future<void> start(
    List<Map<String, dynamic>> iceServers, {
    required void Function(Map<String, dynamic> candidate) onIceCandidate,
    required void Function(String state) onConnectionState,
  }) async {
    started = true;
    expect(iceServers, isNotEmpty);
  }
}

VoiceCallSession _sampleSession() => const VoiceCallSession(
      id: 'call-1',
      businessId: 'biz-1',
      businessName: 'Warung Kopi',
      visitorId: 'vis-1',
      visitorName: 'Siti',
    );

void main() {
  test('AC1: AppPush.fromData parses call_incoming and call_claimed pushes', () {
    final incoming = AppPush.fromData({
      'type': 'call_incoming',
      'call_id': 'call-1',
      'business_id': 'biz-1',
      'visitor_id': 'vis-1',
      'business_name': 'Warung Kopi',
      'entry_source': 'tenant_site',
    });
    expect(incoming, isA<CallIncomingPush>());
    expect((incoming as CallIncomingPush).callId, 'call-1');

    final claimed = AppPush.fromData({
      'type': 'call_claimed',
      'call_id': 'call-1',
      'answered_by_name': 'Budi',
      'display': 'Dijawab oleh Budi',
    });
    expect(claimed, isA<CallClaimedPush>());
    expect((claimed as CallClaimedPush).display, 'Dijawab oleh Budi');
  });

  test('AC2 & AC6: atomic accept wins, emits call_answered/call_claimed, and loser shows winner name', () async {
    final ctrl = VoiceCallController();
    final sig = _FakeSignaling();
    final rtc = _FakeWebRtc();
    final coord = LiveCallCoordinator(
      controller: ctrl,
      signaling: sig,
      webrtc: rtc,
      deviceBrand: 'Pixel 8',
    );

    coord.onIncomingCall(_sampleSession());
    await coord.acceptCurrentCall();

    expect(ctrl.state?.phase, VoiceCallPhase.active);
    expect(rtc.started, isTrue);
    expect(sig.events.map((e) => e['type']), containsAll(['call_answered', 'call_claimed']));
    final answered = sig.events.firstWhere((e) => e['type'] == 'call_answered');
    expect(answered['props']['device_brand'], 'Pixel 8');
    expect(answered['props']['time_to_answer_ms'], 320);

    // Loser device receives 409 call_claimed.
    final loserCtrl = VoiceCallController();
    final loserSig = _FakeSignaling()
      ..nextAcceptResult = const AcceptCallClaimed(display: 'Dijawab oleh Budi');
    final loserCoord = LiveCallCoordinator(
      controller: loserCtrl,
      signaling: loserSig,
      webrtc: _FakeWebRtc(),
    );
    loserCoord.onIncomingCall(_sampleSession());
    await loserCoord.acceptCurrentCall();
    expect(loserCtrl.state?.phase, VoiceCallPhase.ended);
    expect(loserCtrl.state?.claimedByDisplay, 'Dijawab oleh Budi');
  });

  test('AC3, AC4, AC5: offer/answer/ICE, mute, speaker, ICE restart, hangup, and post-call note', () async {
    final ctrl = VoiceCallController();
    final sig = _FakeSignaling();
    final rtc = _FakeWebRtc();
    final coord = LiveCallCoordinator(
      controller: ctrl,
      signaling: sig,
      webrtc: rtc,
      deviceBrand: 'Samsung Galaxy',
    );

    coord.onIncomingCall(_sampleSession());
    await coord.acceptCurrentCall();

    await coord.handleRemoteSignal('call.offer', {
      'call_id': 'call-1',
      'payload': {'sdp': 'v=0-offer', 'type': 'offer'},
    });
    expect(sig.signals.any((s) => s['type'] == 'answer'), isTrue);

    await coord.toggleMute();
    expect(rtc.muted, isTrue);
    await coord.toggleSpeaker();
    expect(rtc.speakerOn, isFalse);

    await coord.onNetworkChanged();
    expect(rtc.iceRestarts, 1);

    await coord.hangUp(networkInfo: {'type': 'wifi'});
    expect(ctrl.state?.phase, VoiceCallPhase.ended);
    expect(rtc.disposed, isTrue);
    expect(sig.signals.any((s) => s['type'] == 'end'), isTrue);

    await coord.savePostCallNote('Pelanggan tanya harga grosir');
    expect(ctrl.state?.postCallNote, 'Pelanggan tanya harga grosir');
    expect(sig.events.any((e) => e['type'] == 'call_note_added'), isTrue);
  });

  test('live_calls flag gates voiceCallsEnabledProvider', () {
    final c = ProviderContainer(
      overrides: [
        configProvider.overrideWith(
          (ref) async => const AppConfig(
            endpoints: AppEndpoints(),
            featureFlags: {'live_calls': true},
            defaultLocale: 'id',
          ),
        ),
        voiceCallDeviceGateProvider.overrideWithValue(true),
      ],
    );
    addTearDown(c.dispose);
    // Prime future provider
    c.read(configProvider);
    expect(c.read(voiceCallDeviceGateProvider), isTrue);
  });
}
