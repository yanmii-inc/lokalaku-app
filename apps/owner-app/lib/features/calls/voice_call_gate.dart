// M003 voice-call gates (TASK-MOB-050, PRD §5.8 / §6.2).
//
// Live calling stays off unless the server feature flag `voice_calls` is on
// AND the real-device gate has passed. TASK-MOB-021 owns the runtime device
// check; until then [voiceCallDeviceGateProvider] is false by default.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/config_provider.dart';

const String kLiveCallsFeatureFlag = 'live_calls';
const String kVoiceCallsFeatureFlag = 'voice_calls';

/// Real-device matrix gate (PRD §6.2). Off until the matrix is signed off.
final voiceCallDeviceGateProvider = Provider<bool>((ref) => false);

/// True only when both the `live_calls` (or legacy `voice_calls`) feature flag
/// and the device gate are on.
final voiceCallsEnabledProvider = Provider<bool>((ref) {
  final config = ref.watch(configProvider).valueOrNull;
  final flagOn = config?.featureFlags[kLiveCallsFeatureFlag] ??
      config?.featureFlags[kVoiceCallsFeatureFlag] ??
      false;
  return flagOn && ref.watch(voiceCallDeviceGateProvider);
});

/// Renders [child] only when live voice calls are fully enabled. Entry points
/// wrap their trigger (call button, incoming banner) in this gate so M003
/// never shows while either gate is off.
class VoiceCallGate extends ConsumerWidget {
  const VoiceCallGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(voiceCallsEnabledProvider)) return const SizedBox.shrink();
    return child;
  }
}
