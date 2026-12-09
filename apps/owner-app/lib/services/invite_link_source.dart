// Invite deep links (TASK-MOB-011 AC2): https app links of the form
//   <origin>/invite?token=<raw>
// open the app (manifest intent filter, same host as the magic-link
// callback); the raw token is parked in [pendingInviteTokenProvider] and the
// auth gate routes into the accept flow. The app_links subscription lives in
// main() (runtime only) so widget tests never touch the plugin channel.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_links/app_links.dart';

/// Token source for inbound invite links (interface for tests/fakes).
abstract class InviteLinkSource {
  Stream<Uri> links();
}

class AppLinksInviteLinkSource implements InviteLinkSource {
  const AppLinksInviteLinkSource();

  @override
  Stream<Uri> links() => AppLinks().uriLinkStream;
}

final inviteLinkSourceProvider = Provider<InviteLinkSource>(
  (ref) => const AppLinksInviteLinkSource(),
);

/// Inbound app links, plugin errors swallowed (untestable platforms and the
/// test environment have no channel — deep links are simply unavailable).
final inviteLinksProvider = StreamProvider<Uri>((ref) {
  return ref.watch(inviteLinkSourceProvider).links().handleError((_) {});
});

/// The raw invite token captured from a deep link but not yet redeemed.
/// While set, the auth gate routes into the join/accept screens.
final pendingInviteTokenProvider = StateProvider<String?>((ref) => null);

/// Extracts the invite token from an app link; null for other paths (the
/// magic-link callback also lands on this host and must be ignored here).
String? inviteTokenFromUri(Uri uri) {
  if (uri.path != '/invite') return null;
  return uri.queryParameters['token'];
}
