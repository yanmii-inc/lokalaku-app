// Team screen widget tests (TASK-MOB-011 AC1 + AC3): invite creation with
// QR + share sheet, pending-invite revoke, member list rendering with the
// §6.12 columns, and removal with the immediate-effect confirmation.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/config.dart';
import 'package:lokalaku/data/team_models.dart';
import 'package:lokalaku/data/team_repository.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/providers/config_provider.dart';
import 'package:lokalaku/screens/team_screen.dart';
import 'package:lokalaku/services/invite_sharer.dart';
import 'fakes.dart';

ProviderContainer _container(FakeTeamRepository repo, FakeInviteSharer sharer) {
  final container = ProviderContainer(overrides: [
    configProvider.overrideWith((ref) async => AppConfig.fromJson(const {})),
    teamRepositoryProvider.overrideWithValue(repo),
    inviteSharerProvider.overrideWithValue(sharer),
  ]);
  addTearDown(container.dispose);
  return container;
}

Future<void> _pumpTeam(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        locale: Locale('id'),
        home: TeamScreen(businessId: 'biz-1'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

TeamMember _member(
  String id,
  String name, {
  bool owner = false,
  bool onDuty = true,
  MemberActivity activity = const MemberActivity(),
  MemberNotificationHealth health = MemberNotificationHealth.unknown,
}) =>
    TeamMember(
      userId: id,
      displayName: name,
      role: owner ? 'owner' : 'staff',
      onDuty: onDuty,
      joinedAt: DateTime.utc(2026, 9, 1),
      activity: activity,
      notificationHealth: health,
    );

void main() {
  final now = DateTime.utc(2026, 10, 1, 8);

  testWidgets('team screen renders members with role, duty, health and activity',
      (tester) async {
    final repo = FakeTeamRepository(
      existingMembers: [
        _member('owner-1', 'Sari', owner: true, onDuty: false),
        _member('staff-1', 'Budi',
            activity: MemberActivity(
              repliesSent: 3,
              medianFirstReplySeconds: 120,
              lastActiveAt: now,
            ),
            health: MemberNotificationHealth.problem),
      ],
      pending: [
        PendingInvite(
          id: 'inv-1',
          invitedName: 'Citra',
          createdAt: now,
          expiresAt: DateTime.utc(2026, 10, 3, 8),
        ),
      ],
    );
    await _pumpTeam(tester, _container(repo, FakeInviteSharer()));

    // Member rows carry the §6.12 columns.
    expect(find.byKey(const Key('member-owner-1')), findsOneWidget);
    expect(find.byKey(const Key('member-staff-1')), findsOneWidget);
    expect(find.text('Sari'), findsOneWidget);
    expect(find.byKey(const Key('member-role-staff-1')), findsOneWidget);
    expect(find.text('Staf'), findsOneWidget);
    expect(find.text('Pemilik'), findsOneWidget);
    expect(find.text('Sedang bertugas'), findsOneWidget);
    expect(find.text('Sedang tidak bertugas'), findsOneWidget);
    expect(find.byKey(const Key('member-health-staff-1')), findsOneWidget);
    expect(find.text('Notifikasi bermasalah'), findsOneWidget);
    expect(find.text('3 balasan (30 hari) · Median balas pertama: 2 menit'),
        findsOneWidget);
    expect(find.textContaining('Aktif'), findsOneWidget);

    // The pending invite is revocable; the owner is not removable.
    expect(find.byKey(const Key('invite-inv-1')), findsOneWidget);
    expect(find.byKey(const Key('invite-revoke-inv-1')), findsOneWidget);
    expect(find.byKey(const Key('member-remove-owner-1')), findsNothing);
    expect(find.byKey(const Key('member-remove-staff-1')), findsOneWidget);
  });

  testWidgets('add staff: name -> invite link + QR + share sheet',
      (tester) async {
    final repo = FakeTeamRepository(
      existingMembers: [_member('owner-1', 'Sari', owner: true)],
    );
    final sharer = FakeInviteSharer();
    await _pumpTeam(tester, _container(repo, sharer));

    await tester.tap(find.byKey(const Key('team-add-staff')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invite-create-dialog')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('invite-name-field')), 'Budi');
    await tester.tap(find.byKey(const Key('invite-create-button')));
    await tester.pumpAndSettle();

    // The sheet shows the same URL in text and QR.
    expect(find.byKey(const Key('invite-link-sheet')), findsOneWidget);
    final urlText = tester.widget<SelectableText>(
        find.byKey(const Key('invite-link-url')));
    final url = urlText.data.toString();
    expect(url, contains('https://app.lokalaku.id/invite?token=raw-token-1'));
    expect(find.byKey(const Key('invite-qr')), findsOneWidget);

    // Share goes through the sharer front (share sheet in production).
    await tester.tap(find.byKey(const Key('invite-share')));
    await tester.pumpAndSettle();
    expect(sharer.shared, hasLength(1));
    expect(sharer.shared.single.text, url);
    expect(sharer.shared.single.subject, 'Undangan dibuat');

    // Closing the sheet: the invite is now pending and revocable.
    await tester.tap(find.byKey(const Key('invite-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invite-link-sheet')), findsNothing);
    expect(repo.createdInvites.single.invitedName, 'Budi');
    expect(find.byKey(const Key('invite-new-1')), findsOneWidget);
    expect(find.byKey(const Key('invite-revoke-new-1')), findsOneWidget);
  });

  testWidgets('revoke pending invite after confirmation', (tester) async {
    final repo = FakeTeamRepository(
      existingMembers: [_member('owner-1', 'Sari', owner: true)],
      pending: [
        PendingInvite(
          id: 'inv-1',
          invitedName: 'Citra',
          createdAt: now,
          expiresAt: DateTime.utc(2026, 10, 3, 8),
        ),
      ],
    );
    await _pumpTeam(tester, _container(repo, FakeInviteSharer()));

    await tester.ensureVisible(find.byKey(const Key('invite-revoke-inv-1')));
    await tester.tap(find.byKey(const Key('invite-revoke-inv-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('revoke-confirm-dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('revoke-confirm-button')));
    await tester.pumpAndSettle();
    expect(repo.revoked, ['inv-1']);
    expect(find.byKey(const Key('invite-inv-1')), findsNothing);
  });

  testWidgets(
      'remove member: confirmation states the immediate effect, then removes',
      (tester) async {
    final repo = FakeTeamRepository(
      existingMembers: [
        _member('owner-1', 'Sari', owner: true),
        _member('staff-1', 'Budi'),
      ],
    );
    await _pumpTeam(tester, _container(repo, FakeInviteSharer()));

    await tester.ensureVisible(find.byKey(const Key('member-remove-staff-1')));
    await tester.tap(find.byKey(const Key('member-remove-staff-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('remove-confirm-dialog')), findsOneWidget);
    // §6.12: the confirmation names the member and the immediate effect.
    expect(find.text('Keluarkan Budi?'), findsOneWidget);
    expect(
        find.byWidgetPredicate((w) =>
            w is Text &&
            (w.data ?? '').contains('langsung') &&
            (w.data ?? '').contains('Budi')),
        findsOneWidget);

    await tester.tap(find.byKey(const Key('remove-confirm-button')));
    await tester.pumpAndSettle();
    expect(
      repo.removed.single,
      (businessId: 'biz-1', userId: 'staff-1'),
    );
    expect(find.byKey(const Key('member-staff-1')), findsNothing);
  });

  testWidgets('member median shows seconds below 90s, minutes above',
      (tester) async {
    final repo = FakeTeamRepository(
      existingMembers: [
        _member('owner-1', 'Sari', owner: true),
        _member('fast', 'Dewi',
            activity: const MemberActivity(
              repliesSent: 1,
              medianFirstReplySeconds: 45,
            )),
        _member('slow', 'Rani',
            activity: const MemberActivity(
              repliesSent: 2,
              medianFirstReplySeconds: 3600,
            )),
      ],
    );
    await _pumpTeam(tester, _container(repo, FakeInviteSharer()));

    // The activity line concatenates replies + median into one Text.
    expect(find.textContaining('45 detik'), findsOneWidget);
    expect(find.textContaining('60 menit'), findsOneWidget);
  });
}
