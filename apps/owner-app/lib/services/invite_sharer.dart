// Android share sheet front (TASK-MOB-011 AC1, PRD §6.12): invite links go
// out through the system share sheet (WhatsApp etc.). The plugin call sits
// behind an interface so widget tests never touch the method channel.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';

abstract class InviteSharer {
  Future<void> share(String text, {String? subject});
}

class SharePlusInviteSharer implements InviteSharer {
  const SharePlusInviteSharer();

  @override
  Future<void> share(String text, {String? subject}) {
    return SharePlus.instance.share(ShareParams(text: text, title: subject));
  }
}

final inviteSharerProvider = Provider<InviteSharer>((ref) {
  if (ref.watch(demoSessionProvider) != null) {
    return DemoInviteSharer();
  }
  return const SharePlusInviteSharer();
});
