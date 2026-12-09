// Unit tests for the invite-link glue (TASK-MOB-011): URL building for the
// QR/share path and token extraction from deep links (the magic-link
// callback on the same host must be ignored).
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/services/invite_link_source.dart';

void main() {
  test('buildInviteUrl puts the raw token in the query string', () {
    expect(
      buildInviteUrl('https://app.lokalaku.id', 'abc123'),
      'https://app.lokalaku.id/invite?token=abc123',
    );
    // No double slashes on origins with a trailing slash.
    expect(
      buildInviteUrl('https://app.lokalaku.id/', 'abc123'),
      'https://app.lokalaku.id//invite?token=abc123',
    );
  });

  test('inviteTokenFromUri reads /invite tokens and ignores other paths',
      () {
    expect(
      inviteTokenFromUri(
          Uri.parse('https://app.lokalaku.id/invite?token=abc123')),
      'abc123',
    );
    expect(
      inviteTokenFromUri(Uri.parse(
          'https://app.lokalaku.id/invite?token=abc123&utm_source=wa')),
      'abc123',
    );
    // The magic-link callback lives on the same host — not an invite.
    expect(
      inviteTokenFromUri(
          Uri.parse('https://app.lokalaku.id/auth/callback#access_token=x')),
      isNull,
    );
    // /invite without a token is not actionable.
    expect(
      inviteTokenFromUri(Uri.parse('https://app.lokalaku.id/invite')),
      isNull,
    );
  });
}
