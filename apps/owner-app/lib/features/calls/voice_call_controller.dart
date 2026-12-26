// Voice call UI state (TASK-MOB-050).
//
// This is the UI-side call-state contract for the full-screen On-Call screen.
// TASK-MOB-021 (WebRTC audio, multi-ring claim, signaling) is not implemented
// yet; when it lands it should drive these transitions (incoming, accept,
// decline, end, fail, toggles, end-and-next) instead of adding another state
// store. No signaling, backend call, or media code lives here.
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum VoiceCallPhase { incoming, active, ended, failed }

enum VoiceCallOutcome { answered, declined, ended, failed }

/// Next visitor waiting in the call queue, shown in the bottom queue strip.
class VoiceCallNext {
  const VoiceCallNext({
    required this.visitorId,
    required this.visitorName,
    this.verified = false,
    this.topic = '',
    this.visits = 0,
    this.waitingSeconds,
  });

  final String visitorId;
  final String visitorName;
  final bool verified;
  final String topic;
  final int visits;
  final int? waitingSeconds;
}

/// Immutable snapshot of one call attempt plus its UI flags.
class VoiceCallSession {
  const VoiceCallSession({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.visitorId,
    required this.visitorName,
    this.visitorVerified = false,
    this.topic = '',
    this.visits = 0,
    this.counterNote = '',
    this.queueCount = 0,
    this.nextCaller,
    this.phase = VoiceCallPhase.incoming,
    this.muted = false,
    this.speakerOn = true,
    this.held = false,
    this.outcome,
    this.errorDetail,
    this.claimedByDisplay,
    this.durationSeconds = 0,
    this.postCallNote = '',
  });

  final String id;
  final String businessId;
  final String businessName;
  final String visitorId;
  final String visitorName;
  final bool visitorVerified;
  final String topic;
  final int visits;
  final String counterNote;
  final int queueCount;
  final VoiceCallNext? nextCaller;
  final VoiceCallPhase phase;
  final bool muted;
  final bool speakerOn;
  final bool held;
  final VoiceCallOutcome? outcome;
  final String? errorDetail;
  final String? claimedByDisplay;
  final int durationSeconds;
  final String postCallNote;

  VoiceCallSession copyWith({
    VoiceCallPhase? phase,
    bool? muted,
    bool? speakerOn,
    bool? held,
    VoiceCallOutcome? outcome,
    String? errorDetail,
    bool clearError = false,
    String? claimedByDisplay,
    int? durationSeconds,
    String? postCallNote,
  }) {
    return VoiceCallSession(
      id: id,
      businessId: businessId,
      businessName: businessName,
      visitorId: visitorId,
      visitorName: visitorName,
      visitorVerified: visitorVerified,
      topic: topic,
      visits: visits,
      counterNote: counterNote,
      queueCount: queueCount,
      nextCaller: nextCaller,
      phase: phase ?? this.phase,
      muted: muted ?? this.muted,
      speakerOn: speakerOn ?? this.speakerOn,
      held: held ?? this.held,
      outcome: outcome ?? this.outcome,
      errorDetail: clearError ? null : (errorDetail ?? this.errorDetail),
      claimedByDisplay: claimedByDisplay ?? this.claimedByDisplay,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      postCallNote: postCallNote ?? this.postCallNote,
    );
  }
}

class VoiceCallController extends StateNotifier<VoiceCallSession?> {
  VoiceCallController() : super(null);

  VoiceCallSession? get currentSession => state;

  /// Starts ringing for [session]. Used by TASK-MOB-021's incoming-call event
  /// and by the demo preview.
  void startIncoming(VoiceCallSession session) {
    state = session.copyWith(
      phase: VoiceCallPhase.incoming,
      muted: false,
      speakerOn: true,
      held: false,
      outcome: null,
      clearError: true,
    );
  }

  /// First member to accept wins; local UI moves straight to the active call.
  void accept() {
    final current = state;
    if (current == null || current.phase != VoiceCallPhase.incoming) return;
    state = current.copyWith(
      phase: VoiceCallPhase.active,
      muted: false,
      speakerOn: true,
      held: false,
      outcome: VoiceCallOutcome.answered,
      clearError: true,
    );
  }

  void decline() {
    final current = state;
    if (current == null || current.phase != VoiceCallPhase.incoming) return;
    state = current.copyWith(
      phase: VoiceCallPhase.ended,
      outcome: VoiceCallOutcome.declined,
      held: false,
    );
  }

  void end() {
    final current = state;
    if (current == null || current.phase != VoiceCallPhase.active) return;
    state = current.copyWith(
      phase: VoiceCallPhase.ended,
      outcome: VoiceCallOutcome.ended,
      held: false,
    );
  }

  /// Mic denied, signaling lost, TURN failure, etc.
  void fail(String detail) {
    final current = state;
    if (current == null) return;
    if (current.phase == VoiceCallPhase.ended || current.phase == VoiceCallPhase.failed) return;
    state = current.copyWith(
      phase: VoiceCallPhase.failed,
      outcome: VoiceCallOutcome.failed,
      held: false,
      errorDetail: detail,
    );
  }

  void toggleMute() {
    final current = state;
    if (current == null || current.phase != VoiceCallPhase.active) return;
    state = current.copyWith(muted: !current.muted);
  }

  void toggleSpeaker() {
    final current = state;
    if (current == null || current.phase != VoiceCallPhase.active) return;
    state = current.copyWith(speakerOn: !current.speakerOn);
  }

  void toggleHold() {
    final current = state;
    if (current == null || current.phase != VoiceCallPhase.active) return;
    state = current.copyWith(held: !current.held);
  }

  /// Stops ringing on loser devices with `"Dijawab oleh {nama}"`.
  void markClaimedByOther(String display) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(
      phase: VoiceCallPhase.ended,
      outcome: VoiceCallOutcome.answered,
      claimedByDisplay: display,
      errorDetail: display,
      held: false,
    );
  }

  void setDurationSeconds(int seconds) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(durationSeconds: seconds);
  }

  void setPostCallNote(String note) {
    final current = state;
    if (current == null) return;
    state = current.copyWith(postCallNote: note);
  }

  /// Ends the active call and brings the next queued visitor to ringing.
  void endAndNext() {
    final current = state;
    if (current == null || current.phase != VoiceCallPhase.active) return;
    final next = current.nextCaller;
    if (next == null) {
      end();
      return;
    }
    state = VoiceCallSession(
      id: '${current.id}-next',
      businessId: current.businessId,
      businessName: current.businessName,
      visitorId: next.visitorId,
      visitorName: next.visitorName,
      visitorVerified: next.verified,
      topic: next.topic,
      visits: next.visits,
      counterNote: current.counterNote,
      queueCount: current.queueCount > 1 ? current.queueCount - 1 : 0,
      nextCaller: null,
      phase: VoiceCallPhase.incoming,
      speakerOn: true,
    );
  }

  void reset() => state = null;
}

final voiceCallControllerProvider = StateNotifierProvider<VoiceCallController, VoiceCallSession?>(
  (ref) => VoiceCallController(),
);
