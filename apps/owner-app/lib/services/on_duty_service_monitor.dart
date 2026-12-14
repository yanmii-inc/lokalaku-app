// On-duty persistent notification (TASK-MOB-012 AC3, PRD §6.5): while a
// member is ON duty the app SHOULD keep a persistent (foreground-service)
// notification so late model Android does not kill the process between
// visitor calls. The plugin call sits behind an interface — like
// InviteSharer/CallbackLauncher — so widget tests mock the channel.
//
// Minimal MethodChannel front: the manifest declares the dataSync
// foreground service + its Android 14 permissions; the native half (a tiny
// ForegroundService + channel handler) lands with the OPS-004 Firebase /
// native bootstrap that owns MainActivity. Where no native handler exists
// the calls degrade to a no-op (MissingPluginException is swallowed) — the
// toggle state itself never depends on the notification.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';

abstract class OnDutyServiceMonitor {
  /// Shows the persistent notification (starts the foreground service).
  Future<void> start({required String title});

  /// Removes it (stops the service).
  Future<void> stop();
}

class MethodChannelOnDutyServiceMonitor implements OnDutyServiceMonitor {
  const MethodChannelOnDutyServiceMonitor();

  static const _channel = MethodChannel('lokalaku/on_duty_service');

  @override
  Future<void> start({required String title}) async {
    try {
      await _channel.invokeMethod<void>('start', {'title': title, 'type': 'dataSync'});
    } on PlatformException {
      // Native side present but refused (e.g. permission) — the duty state
      // is server-side and unaffected; the health screen is the place that
      // surfaces notification problems.
    } on MissingPluginException {
      // Native half not wired yet — no-op by design.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException {
      // Same degradation as start.
    } on MissingPluginException {
      // No native handler — no-op by design.
    }
  }
}

final onDutyServiceMonitorProvider = Provider<OnDutyServiceMonitor>((ref) {
  if (ref.watch(demoSessionProvider) != null) {
    return DemoOnDutyServiceMonitor();
  }
  return const MethodChannelOnDutyServiceMonitor();
});
