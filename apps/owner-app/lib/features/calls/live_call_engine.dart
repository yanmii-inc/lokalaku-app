// Live WebRTC audio + multi-ring signaling coordinator (TASK-MOB-021).
//
// Bridges VoiceCallController UI state with the owned Rust backend signaling
// endpoints (/calls/{id}/accept, /decline, /signal, /turn-credentials) and
// flutter_webrtc audio-only peer connections (Opus AEC/NS/AGC + ICE restart).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../services/http_api_client.dart';
import '../../services/rust_api_client.dart';
import 'voice_call_controller.dart';

class TurnServerConfig {
  const TurnServerConfig({
    required this.username,
    required this.credential,
    required this.turnUris,
    required this.stunUris,
  });

  final String username;
  final String credential;
  final List<String> turnUris;
  final List<String> stunUris;

  List<Map<String, dynamic>> toIceServers() {
    final list = <Map<String, dynamic>>[];
    if (stunUris.isNotEmpty) {
      list.add({'urls': stunUris});
    }
    if (turnUris.isNotEmpty) {
      list.add({
        'urls': turnUris,
        'username': username,
        'credential': credential,
      });
    }
    return list;
  }
}

sealed class AcceptCallResult {
  const AcceptCallResult();
}

class AcceptCallWon extends AcceptCallResult {
  const AcceptCallWon({required this.answeredByName, this.timeToAnswerMs});
  final String answeredByName;
  final int? timeToAnswerMs;
}

class AcceptCallClaimed extends AcceptCallResult {
  const AcceptCallClaimed({required this.display});
  final String display;
}

abstract class CallSignalingClient {
  Future<AcceptCallResult> acceptCall(String callId);
  Future<void> declineCall(String callId);
  Future<void> sendSignal(String callId, String type, Map<String, dynamic> payload);
  Future<TurnServerConfig?> fetchTurnCredentials(String callId);
  Future<void> logEvent(
    String businessId,
    String eventType,
    Map<String, dynamic> props,
  );
}

class RustCallSignalingClient implements CallSignalingClient {
  RustCallSignalingClient(this._api);

  final RustApiClient _api;

  @override
  Future<AcceptCallResult> acceptCall(String callId) async {
    try {
      final res = await _api.post('/calls/$callId/accept');
      return AcceptCallWon(
        answeredByName: (res['answered_by_name'] as String?) ?? '',
        timeToAnswerMs: res['time_to_answer_ms'] as int?,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        final display = _extractClaimedDisplay(e.message) ?? 'Dijawab oleh tim lain';
        return AcceptCallClaimed(display: display);
      }
      rethrow;
    }
  }

  @override
  Future<void> declineCall(String callId) async {
    await _api.post('/calls/$callId/decline');
  }

  @override
  Future<void> sendSignal(
    String callId,
    String type,
    Map<String, dynamic> payload,
  ) async {
    await _api.post(
      '/calls/$callId/signal',
      body: {'type': type, 'payload': payload},
    );
  }

  @override
  Future<TurnServerConfig?> fetchTurnCredentials(String callId) async {
    try {
      final res = await _api.get('/turn-credentials', query: {'call': callId});
      final uris = (res['uris'] as List<dynamic>? ?? const []).cast<String>();
      final turnUris = (res['turn_uris'] as List<dynamic>? ??
              uris.where((u) => u.startsWith('turn')).toList())
          .cast<String>();
      final stunUris = (res['stun_uris'] as List<dynamic>? ??
              uris.where((u) => u.startsWith('stun')).toList())
          .cast<String>();
      return TurnServerConfig(
        username: (res['username'] as String?) ?? '',
        credential: (res['credential'] as String?) ?? '',
        turnUris: turnUris,
        stunUris: stunUris,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> logEvent(
    String businessId,
    String eventType,
    Map<String, dynamic> props,
  ) async {
    try {
      await _api.post(
        '/businesses/$businessId/events',
        body: {'type': eventType, 'props': props},
      );
    } catch (_) {
      // Non-fatal telemetry.
    }
  }

  static String? _extractClaimedDisplay(String message) {
    final idx = message.indexOf('{');
    if (idx < 0) return null;
    try {
      final body = jsonDecode(message.substring(idx)) as Map<String, dynamic>;
      if (body['display'] is String) return body['display'] as String;
      if (body['answered_by_name'] is String) {
        return 'Dijawab oleh ${body['answered_by_name']}';
      }
    } catch (_) {
      // ignore
    }
    return null;
  }
}

abstract class WebRtcAudioAdapter {
  Future<void> start(
    List<Map<String, dynamic>> iceServers, {
    required void Function(Map<String, dynamic> candidate) onIceCandidate,
    required void Function(String state) onConnectionState,
  });
  Future<Map<String, dynamic>> createAnswerForOffer(String sdp, String type);
  Future<void> addIceCandidate(Map<String, dynamic> candidate);
  Future<void> setMuted(bool muted);
  Future<void> setSpeakerphone(bool on);
  Future<void> restartIce();
  Future<void> dispose();
}

class FlutterWebRtcAudioAdapter implements WebRtcAudioAdapter {
  RTCPeerConnection? _pc;
  MediaStream? _localStream;

  @override
  Future<void> start(
    List<Map<String, dynamic>> iceServers, {
    required void Function(Map<String, dynamic> candidate) onIceCandidate,
    required void Function(String state) onConnectionState,
  }) async {
    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': {
        'echoCancellation': true,
        'noiseSuppression': true,
        'autoGainControl': true,
      },
      'video': false,
    });

    _pc = await createPeerConnection({'iceServers': iceServers});
    for (final track in _localStream!.getAudioTracks()) {
      await _pc!.addTrack(track, _localStream!);
    }
    _pc!.onIceCandidate = (c) {
      if (c.candidate == null) return;
      onIceCandidate({
        'candidate': c.candidate,
        'sdpMid': c.sdpMid,
        'sdpMLineIndex': c.sdpMLineIndex,
      });
    };
    _pc!.onConnectionState = (state) {
      onConnectionState(state.name);
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        unawaited(restartIce());
      }
    };
  }

  @override
  Future<Map<String, dynamic>> createAnswerForOffer(String sdp, String type) async {
    final pc = _pc;
    if (pc == null) {
      throw StateError('PeerConnection not initialized');
    }
    await pc.setRemoteDescription(RTCSessionDescription(sdp, type));
    final answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);
    return {'sdp': answer.sdp, 'type': answer.type ?? 'answer'};
  }

  @override
  Future<void> addIceCandidate(Map<String, dynamic> candidate) async {
    final pc = _pc;
    if (pc == null) return;
    await pc.addCandidate(
      RTCIceCandidate(
        candidate['candidate'] as String?,
        candidate['sdpMid'] as String?,
        candidate['sdpMLineIndex'] as int?,
      ),
    );
  }

  @override
  Future<void> setMuted(bool muted) async {
    final stream = _localStream;
    if (stream == null) return;
    for (final track in stream.getAudioTracks()) {
      track.enabled = !muted;
    }
  }

  @override
  Future<void> setSpeakerphone(bool on) async {
    try {
      await Helper.setSpeakerphoneOn(on);
    } catch (_) {
      // Unsupported on web/desktop test hosts.
    }
  }

  @override
  Future<void> restartIce() async {
    await _pc?.restartIce();
  }

  @override
  Future<void> dispose() async {
    try {
      for (final t in _localStream?.getTracks() ?? const <MediaStreamTrack>[]) {
        await t.stop();
      }
      await _localStream?.dispose();
    } catch (_) {}
    _localStream = null;
    try {
      await _pc?.close();
    } catch (_) {}
    _pc = null;
  }
}

class LiveCallCoordinator {
  LiveCallCoordinator({
    required VoiceCallController controller,
    required CallSignalingClient signaling,
    required WebRtcAudioAdapter webrtc,
    this.deviceBrand = 'Android',
  })  : _controller = controller,
        _signaling = signaling,
        _webrtc = webrtc;

  final VoiceCallController _controller;
  final CallSignalingClient _signaling;
  final WebRtcAudioAdapter _webrtc;
  final String deviceBrand;

  DateTime? _ringStartedAt;
  Timer? _durationTimer;
  int _elapsedSeconds = 0;
  final List<Map<String, dynamic>> _pendingIce = [];
  bool _hasRemoteOffer = false;

  void onIncomingCall(VoiceCallSession session) {
    _ringStartedAt = DateTime.now();
    _elapsedSeconds = 0;
    _hasRemoteOffer = false;
    _pendingIce.clear();
    _controller.startIncoming(session);
  }

  Future<void> acceptCurrentCall() async {
    final session = _controller.currentSession;
    if (session == null || session.phase != VoiceCallPhase.incoming) return;

    final result = await _signaling.acceptCall(session.id);
    if (result is AcceptCallClaimed) {
      _controller.markClaimedByOther(result.display);
      return;
    }

    final won = result as AcceptCallWon;
    final tta = won.timeToAnswerMs ??
        (_ringStartedAt != null
            ? DateTime.now().difference(_ringStartedAt!).inMilliseconds
            : 0);

    _controller.accept();
    _startDurationTimer();

    unawaited(_signaling.logEvent(session.businessId, 'call_answered', {
      'call_id': session.id,
      'time_to_answer_ms': tta,
      'device_brand': deviceBrand,
    }));
    unawaited(_signaling.logEvent(session.businessId, 'call_claimed', {
      'call_id': session.id,
      'answered_by_name': won.answeredByName,
      'time_to_answer_ms': tta,
      'device_brand': deviceBrand,
    }));

    final turn = await _signaling.fetchTurnCredentials(session.id);
    try {
      await _webrtc.start(
        turn?.toIceServers() ?? const [],
        onIceCandidate: (cand) {
          unawaited(_signaling.sendSignal(session.id, 'ice', cand));
        },
        onConnectionState: (state) {
          if (state.toLowerCase().contains('connected')) {
            unawaited(_signaling.sendSignal(session.id, 'connected', {}));
          }
        },
      );
      await _webrtc.setSpeakerphone(session.speakerOn);
    } catch (e) {
      _controller.fail('Audio gagal tersambung: $e');
      await _webrtc.dispose();
    }
  }

  Future<void> declineCurrentCall() async {
    final session = _controller.currentSession;
    if (session == null || session.phase != VoiceCallPhase.incoming) return;
    _controller.decline();
    await _signaling.declineCall(session.id);
  }

  Future<void> handleRemoteSignal(String event, Map<String, dynamic> payload) async {
    final session = _controller.currentSession;
    final callId = payload['call_id'] as String?;
    if (session == null || (callId != null && callId != session.id)) return;

    switch (event) {
      case 'call.claimed':
        if (session.phase == VoiceCallPhase.incoming) {
          final display = (payload['display'] as String?) ??
              'Dijawab oleh ${payload['answered_by_name'] ?? 'tim lain'}';
          _controller.markClaimedByOther(display);
          await _webrtc.dispose();
        }
      case 'call.offer':
        final inner = (payload['payload'] as Map<String, dynamic>?) ?? const {};
        final sdp = inner['sdp'] as String?;
        final type = (inner['type'] as String?) ?? 'offer';
        if (sdp != null) {
          final answer = await _webrtc.createAnswerForOffer(sdp, type);
          _hasRemoteOffer = true;
          for (final cand in _pendingIce) {
            await _webrtc.addIceCandidate(cand);
          }
          _pendingIce.clear();
          await _signaling.sendSignal(session.id, 'answer', answer);
        }
      case 'call.ice':
        if (payload['from'] == 'owner') return;
        final inner = (payload['payload'] as Map<String, dynamic>?) ?? const {};
        if (_hasRemoteOffer) {
          await _webrtc.addIceCandidate(inner);
        } else {
          _pendingIce.add(inner);
        }
      case 'call.ended':
      case 'call.timeout':
      case 'call.cancelled':
        _stopDurationTimer();
        await _webrtc.dispose();
        if (session.phase == VoiceCallPhase.active) {
          _controller.end();
        } else if (session.phase == VoiceCallPhase.incoming) {
          _controller.decline();
        }
    }
  }

  Future<void> toggleMute() async {
    _controller.toggleMute();
    final muted = _controller.currentSession?.muted ?? false;
    await _webrtc.setMuted(muted);
  }

  Future<void> toggleSpeaker() async {
    _controller.toggleSpeaker();
    final on = _controller.currentSession?.speakerOn ?? true;
    await _webrtc.setSpeakerphone(on);
  }

  Future<void> onNetworkChanged() async {
    if (_controller.currentSession?.phase == VoiceCallPhase.active) {
      await _webrtc.restartIce();
    }
  }

  Future<void> hangUp({Map<String, dynamic> networkInfo = const {}}) async {
    final session = _controller.currentSession;
    _stopDurationTimer();
    _controller.end();
    await _webrtc.dispose();
    if (session != null) {
      await _signaling.sendSignal(session.id, 'end', {
        'device_brand': deviceBrand,
        'network_info': networkInfo,
        'duration_seconds': _elapsedSeconds,
      });
    }
  }

  Future<void> savePostCallNote(String note) async {
    final session = _controller.currentSession;
    if (session == null) return;
    final trimmed = note.trim();
    _controller.setPostCallNote(trimmed);
    if (trimmed.isNotEmpty) {
      await _signaling.logEvent(session.businessId, 'call_note_added', {
        'call_id': session.id,
        'note': trimmed,
      });
    }
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSeconds++;
      _controller.setDurationSeconds(_elapsedSeconds);
    });
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  void dispose() {
    _stopDurationTimer();
    if (!kIsWeb) {
      unawaited(_webrtc.dispose());
    }
  }
}
