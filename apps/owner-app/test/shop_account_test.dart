// Account Settings (Figma frames 36:425 mobile, 36:520 desktop): personal
// profile editing, session sign-out, account deletion (including last-owner
// refusal), responsive layout, localization and accessibility checks.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/data/account_repository.dart';

import 'fakes.dart';
import 'shop_harness.dart';

Future<void> _openAccount(WidgetTester tester, {bool desktop = false}) async {
  if (desktop) {
    await tester.tap(find.byKey(const Key('shop-desktop-tab-account')));
  } else {
    await tester.tap(find.byKey(const Key('shop-account-avatar')));
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mobile Account shows profile card and saves name and phone', (tester) async {
    final h = await pumpShop(tester);
    await _openAccount(tester);

    expect(find.text('Account Settings'), findsOneWidget);
    expect(find.text('Profile & security'), findsOneWidget);
    expect(find.byKey(const Key('shop-profile-card')), findsOneWidget);
    expect(find.text('Sam Rivera'), findsWidgets);
    expect(find.text('Owner · Cedar Street Optical'), findsOneWidget);
    expect(find.byKey(const Key('shop-account-back')), findsOneWidget);

    final emailField = tester.widget<TextField>(find.byKey(const Key('shop-profile-email-field')));
    expect(emailField.controller!.text, 'sam@cedaroptical.com');
    expect(emailField.readOnly, isTrue);
    expect(
      tester.widget<TextField>(find.byKey(const Key('shop-profile-name-field'))).controller!.text,
      'Sam Rivera',
    );
    expect(
      tester.widget<TextField>(find.byKey(const Key('shop-profile-phone-field'))).controller!.text,
      '+1 (503) 555-0192',
    );

    await tester.enterText(find.byKey(const Key('shop-profile-name-field')), 'Morgan Shaw');
    await tester.enterText(find.byKey(const Key('shop-profile-phone-field')), '+1 (503) 555-0100');
    await tester.tap(find.byKey(const Key('shop-save-profile')));
    await tester.pumpAndSettle();

    expect(h.account.saves, hasLength(1));
    expect(h.account.saves.single.displayName, 'Morgan Shaw');
    expect(h.account.saves.single.phone, '+1 (503) 555-0100');
    expect(find.text('Saved'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shop-account-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-brand-card')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('shop-account-avatar')), matching: find.text('MS')),
      findsOneWidget,
    );
  });

  testWidgets('mobile Account validates required name and save failures', (tester) async {
    final account = FakeAccountRepository(saveError: Exception('offline'));
    await pumpShop(tester, accountRepository: account);
    await _openAccount(tester);

    await tester.enterText(find.byKey(const Key('shop-profile-name-field')), '   ');
    await tester.tap(find.byKey(const Key('shop-save-profile')));
    await tester.pumpAndSettle();
    expect(account.saves, isEmpty);
    expect(find.text('Enter your full name first'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('shop-profile-name-field')), 'Sam Rivera');
    await tester.tap(find.byKey(const Key('shop-save-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Could not save profile. Try again.'), findsOneWidget);
  });

  testWidgets('account load failure offers retry', (tester) async {
    final account = FakeAccountRepository(loadError: Exception('offline'));
    await pumpShop(tester, accountRepository: account);
    await _openAccount(tester);

    expect(find.byKey(const Key('shop-profile-card')), findsOneWidget);
    expect(find.text('Could not load your account profile.'), findsOneWidget);
    expect(find.byKey(const Key('shop-session-card')), findsOneWidget);

    account.loadError = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Sam Rivera'), findsWidgets);
    expect(find.byKey(const Key('shop-profile-name-field')), findsOneWidget);
  });

  testWidgets('mobile back returns to the section Account was opened from', (tester) async {
    await pumpShop(tester);

    await tester.tap(find.byKey(const Key('shop-tab-staffs')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-staffs-scroll')), findsOneWidget);

    await _openAccount(tester);
    await tester.tap(find.byKey(const Key('shop-account-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-staffs-scroll')), findsOneWidget);
    expect(find.byKey(const Key('shop-counter-team-card')), findsOneWidget);

    await _openAccount(tester);
    await tester.tap(find.byKey(const Key('shop-account-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-staffs-scroll')), findsOneWidget);
  });

  testWidgets('sign out delegates to the auth gateway', (tester) async {
    final h = await pumpShop(tester);
    await _openAccount(tester);
    await scrollShopTo(
      tester,
      find.byKey(const Key('shop-sign-out')),
      scrollKey: 'shop-account-scroll',
    );

    await tester.tap(find.byKey(const Key('shop-sign-out')));
    await tester.pumpAndSettle();
    expect(h.gateway.signOuts, 1);
  });

  testWidgets('delete account requires confirmation then deletes and signs out', (tester) async {
    final h = await pumpShop(tester);
    await _openAccount(tester);
    await scrollShopTo(
      tester,
      find.byKey(const Key('shop-delete-account')),
      scrollKey: 'shop-account-scroll',
    );

    await tester.tap(find.byKey(const Key('shop-delete-account')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-delete-confirm-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shop-delete-cancel')));
    await tester.pumpAndSettle();
    expect(h.account.deleteCalls, 0);
    expect(h.gateway.signOuts, 0);

    await tester.tap(find.byKey(const Key('shop-delete-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-delete-confirm')));
    await tester.pumpAndSettle();
    expect(h.account.deleteCalls, 1);
    expect(h.gateway.signOuts, 1);
  });

  testWidgets('last-owner refusal and delete errors show localized messages', (tester) async {
    final lastOwner = FakeAccountRepository()
      ..deleteError = const LastOwnerMustDeleteBusinessException();
    final h = await pumpShop(tester, accountRepository: lastOwner);
    await _openAccount(tester);
    await scrollShopTo(
      tester,
      find.byKey(const Key('shop-delete-account')),
      scrollKey: 'shop-account-scroll',
    );
    await tester.tap(find.byKey(const Key('shop-delete-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-delete-confirm')));
    await tester.pumpAndSettle();
    expect(
      find.text('You are the last owner of this partner. Delete the partner first in Settings.'),
      findsOneWidget,
    );
    expect(h.gateway.signOuts, 0);

    // Let the snackbar dismiss so it no longer covers the delete pill.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    lastOwner.deleteError = Exception('offline');
    await scrollShopTo(
      tester,
      find.byKey(const Key('shop-delete-account')),
      scrollKey: 'shop-account-scroll',
    );
    await tester.tap(find.byKey(const Key('shop-delete-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Could not delete your account. Try again.'), findsOneWidget);
    expect(h.gateway.signOuts, 0);
  });

  testWidgets('desktop Account uses constrained card, side-by-side fields and back pill', (
    tester,
  ) async {
    final h = await pumpShop(tester, size: const Size(1280, 1024));
    await _openAccount(tester, desktop: true);

    expect(find.text('Account Settings'), findsOneWidget);
    expect(
      find.text('Manage your personal staff profile, session, and account access'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('shop-profile-card')), findsOneWidget);
    final cardWidth = tester.getSize(find.byKey(const Key('shop-profile-card'))).width;
    expect(cardWidth, lessThanOrEqualTo(716));

    final emailTop = tester.getTopLeft(find.byKey(const Key('shop-profile-email-field')));
    final phoneTop = tester.getTopLeft(find.byKey(const Key('shop-profile-phone-field')));
    expect(emailTop.dy, phoneTop.dy);
    expect(phoneTop.dx, greaterThan(emailTop.dx));

    expect(find.byKey(const Key('shop-account-back')), findsNothing);
    expect(find.byKey(const Key('shop-sign-out')), findsOneWidget);
    expect(find.byKey(const Key('shop-delete-account')), findsOneWidget);

    await tester.tap(find.byKey(const Key('shop-save-profile')));
    await tester.pumpAndSettle();
    expect(h.account.saves, hasLength(1));

    await tester.tap(find.byKey(const Key('shop-back-to-presence')));
    await tester.pumpAndSettle();
    expect(find.text('Partner & Website Presence'), findsOneWidget);
    expect(find.byKey(const Key('shop-brand-card')), findsOneWidget);
  });

  testWidgets('staff can open Account and sees staff role label', (tester) async {
    await pumpShop(tester, role: 'staff', currentUserId: 'user-maya');
    await _openAccount(tester);
    expect(find.text('Account Settings'), findsOneWidget);
    expect(find.text('Staff · Cedar Street Optical'), findsOneWidget);
  });

  testWidgets('account controls meet 48dp target and tolerate 1.3x text', (tester) async {
    await pumpShop(tester, textScale: 1.3);
    await _openAccount(tester);

    final backSize = tester.getSize(find.byKey(const Key('shop-account-back')));
    expect(backSize.width, greaterThanOrEqualTo(48));
    expect(backSize.height, greaterThanOrEqualTo(48));
    final saveSize = tester.getSize(find.byKey(const Key('shop-save-profile')));
    expect(saveSize.height, greaterThanOrEqualTo(48));

    await scrollShopTo(
      tester,
      find.byKey(const Key('shop-delete-account')),
      scrollKey: 'shop-account-scroll',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Indonesian locale localizes Account copy', (tester) async {
    await pumpShop(tester, locale: const Locale('id'));
    await _openAccount(tester);
    expect(find.text('Pengaturan Akun'), findsOneWidget);
    expect(find.text('Profil & keamanan'), findsOneWidget);
    expect(find.text('Nama Lengkap'), findsOneWidget);
    expect(find.text('Simpan Profil'), findsOneWidget);
    await scrollShopTo(
      tester,
      find.byKey(const Key('shop-delete-account')),
      scrollKey: 'shop-account-scroll',
    );
    expect(find.text('Hapus Akun'), findsWidgets);
  });
}
