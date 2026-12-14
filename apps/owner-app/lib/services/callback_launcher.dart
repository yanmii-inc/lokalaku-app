// §6.7 callback actions front (TASK-MOB-013 AC1): "Call back" opens the
// dialer (tel: with an external intent = ACTION_DIAL semantics — no
// CALL_PHONE permission needed), WhatsApp opens wa.me with a prefilled
// text. Like InviteSharer, the plugin call sits behind an interface so
// widget tests never touch url_launcher's method channel.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/callback_repository.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';

abstract class CallbackLauncher {
  Future<bool> dial(String phone);

  /// [phone] is stripped to digits (wa.me host format); [message] becomes
  /// the ?text= prefill.
  Future<bool> whatsapp({required String phone, required String message});
}

class UrlLauncherCallbackLauncher implements CallbackLauncher {
  const UrlLauncherCallbackLauncher();

  @override
  Future<bool> dial(String phone) {
    return launchUrl(
      Uri(scheme: 'tel', path: phone),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Future<bool> whatsapp({required String phone, required String message}) {
    return launchUrl(
      Uri.https('wa.me', '/${phoneDigits(phone)}', {'text': message}),
      mode: LaunchMode.externalApplication,
    );
  }
}

final callbackLauncherProvider = Provider<CallbackLauncher>((ref) {
  if (ref.watch(demoSessionProvider) != null) {
    return DemoCallbackLauncher();
  }
  return const UrlLauncherCallbackLauncher();
});
