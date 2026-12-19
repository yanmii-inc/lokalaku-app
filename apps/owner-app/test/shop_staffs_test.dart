// Shop Staffs (Figma frame 36:126) and desktop compact staff card:
// roster rendering, online/away toggles (self only), Add Staff invite flow,
// empty/error states and role gating.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shop_harness.dart';

void main() {
  testWidgets('mobile Staffs shows Counter Team summary and roster', (tester) async {
    await pumpShop(tester);

    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-staffs-scroll')), findsOneWidget);
    expect(find.text('Counter Team'), findsOneWidget);
    expect(find.text('3 members · 2 on counter duty'), findsOneWidget);
    expect(find.byKey(const Key('shop-online-count')), findsOneWidget);
    expect(find.text('2 Online'), findsOneWidget);
    expect(find.text('Sam Rivera'), findsOneWidget);
    expect(find.text('Maya Lin'), findsOneWidget);
    expect(find.text('Alex Torres'), findsOneWidget);
    expect(find.text('Owner'), findsWidgets);
    expect(find.text('Staff'), findsWidgets);
    expect(find.text('sam@cedaroptical.com'), findsOneWidget);
    expect(find.text('Counter Routing'), findsOneWidget);
    expect(find.byKey(const Key('shop-add-staff-header')), findsOneWidget);
    expect(find.byKey(const Key('shop-account-avatar')), findsOneWidget);
    expect(find.text('Cedar Street Optical'), findsOneWidget);
  });

  testWidgets('toggling own status updates optimistic UI and repository', (tester) async {
    final h = await pumpShop(tester);
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('staff-status-user-owner')));
    await tester.pumpAndSettle();
    expect(h.team.onDutyWrites, [false]);
    expect(find.text('3 members · 1 on counter duty'), findsOneWidget);
    expect(find.text('1 Online'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('staff-status-user-owner')),
        matching: find.text('Away'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('staff-status-user-owner')));
    await tester.pumpAndSettle();
    expect(h.team.onDutyWrites, [false, true]);
    expect(find.text('2 Online'), findsOneWidget);
  });

  testWidgets('tapping another member status is display-only', (tester) async {
    final h = await pumpShop(tester);
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('staff-status-user-alex')));
    await tester.pumpAndSettle();
    expect(h.team.onDutyWrites, isEmpty);
    expect(find.text('Counter Routing'), findsWidgets);
    expect(find.text('2 Online'), findsOneWidget);
  });

  testWidgets('failed status write reverts optimistic state', (tester) async {
    final team = FakeTeamRepository(existingMembers: sampleRoster())..onDutyError = true;
    final h = await pumpShop(tester, teamRepository: team);
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('staff-status-user-owner')));
    await tester.pumpAndSettle();
    expect(h.team.onDutyWrites, isEmpty);
    expect(find.text('2 Online'), findsOneWidget);
    expect(find.text("Couldn't update your on-duty status. Try again."), findsOneWidget);
  });

  testWidgets('Add Staff creates invite and opens share sheet', (tester) async {
    final h = await pumpShop(tester);
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-add-staff-header')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invite-create-dialog')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('invite-name-field')), 'Nadia');
    await tester.tap(find.byKey(const Key('invite-create-button')));
    await tester.pumpAndSettle();

    expect(h.team.createdInvites, hasLength(1));
    expect(h.team.createdInvites.single.invitedName, 'Nadia');
    expect(find.byKey(const Key('invite-link-sheet')), findsOneWidget);
    expect(find.byKey(const Key('invite-qr')), findsOneWidget);
    await tester.tap(find.byKey(const Key('invite-share')));
    await tester.pumpAndSettle();
    expect(h.sharer.shared, hasLength(1));
    expect(h.sharer.shared.single.text, contains('raw-token-1'));
    await tester.tap(find.byKey(const Key('invite-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invite-link-sheet')), findsNothing);
  });

  testWidgets('staff role hides Add Staff and only toggles own row', (tester) async {
    final h = await pumpShop(tester, role: 'staff', currentUserId: 'user-maya');
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-add-staff-header')), findsNothing);
    await tester.tap(find.byKey(const Key('staff-status-user-alex')));
    await tester.pumpAndSettle();
    expect(h.team.onDutyWrites, isEmpty);
    await tester.tap(find.byKey(const Key('staff-status-user-maya')));
    await tester.pumpAndSettle();
    expect(h.team.onDutyWrites, [false]);
  });

  testWidgets('empty roster has a friendly summary state', (tester) async {
    final emptyTeam = FakeTeamRepository(existingMembers: const []);
    await pumpShop(tester, teamRepository: emptyTeam);
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();
    expect(find.text('No staff yet.'), findsOneWidget);
    expect(find.text('0 members · 0 on counter duty'), findsOneWidget);
    expect(find.text('0 Online'), findsOneWidget);
  });

  testWidgets('team load error recovers on retry', (tester) async {
    final failingTeam = FakeTeamRepository(existingMembers: sampleRoster())
      ..membersError = StateError('network');
    await pumpShop(tester, teamRepository: failingTeam);
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();
    expect(find.text('Could not load team.'), findsOneWidget);
    failingTeam.membersError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Sam Rivera'), findsOneWidget);
  });

  testWidgets('desktop Presence embeds the compact Staffs card with add flow', (tester) async {
    final h = await pumpShop(tester, size: const Size(1280, 1024));

    expect(find.byKey(const Key('shop-staff-summary-card')), findsOneWidget);
    expect(find.byKey(const Key('shop-tab-staffs')), findsNothing);
    expect(find.text('Sam Rivera'), findsOneWidget);
    expect(find.text('Maya Lin'), findsOneWidget);
    expect(find.text('Alex Torres'), findsOneWidget);

    await tester.tap(find.byKey(const Key('staff-status-user-owner')));
    await tester.pumpAndSettle();
    expect(h.team.onDutyWrites, [false]);

    await tester.tap(find.byKey(const Key('shop-add-staff')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invite-create-dialog')), findsOneWidget);
  });

  testWidgets('1.3x text scale Staffs does not overflow', (tester) async {
    await pumpShop(tester, textScale: 1.3);
    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();
    await scrollShopTo(
      tester,
      find.byKey(const Key('home-settings')),
      scrollKey: 'shop-staffs-scroll',
    );
    expect(tester.takeException(), isNull);
  });
}
