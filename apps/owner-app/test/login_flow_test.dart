// TASK-MOB-002 widget tests: login screen mirrors the state machine
// (sending spinner, link-sent message, error text) and the membership gate
// routes none -> business setup / ready -> home.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lokalaku/app.dart';
import 'package:lokalaku/auth/membership_loader.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/business_setup_screen.dart';
import 'package:lokalaku/screens/home_screen.dart';
import 'package:lokalaku/screens/login_screen.dart';
import 'fakes.dart';

FakeGateway gatewayOf() => FakeGateway();

ProviderContainer _scope(
  WidgetTester tester, {
  required FakeGateway gateway,
  required MembershipLoader loader,
  bool gateSending = false,
}) {
  if (gateSending) gateway.gate = Completer<void>();
  final container = ProviderContainer(
    overrides: baseOverrides(gateway: gateway, loader: loader),
  );
  addTearDown(container.dispose);
  return container;
}

Widget _app(ProviderContainer container, Widget home) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      locale: const Locale('id'),
      home: home,
    ),
  );
}

void main() {
  testWidgets('email label is not duplicated when the field is focused', (tester) async {
    final gateway = gatewayOf();
    final container = _scope(tester, gateway: gateway, loader: (_) async => []);
    await tester.pumpWidget(_app(container, const LoginScreen()));

    expect(find.text('Email'), findsOneWidget);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.text('Email'), findsOneWidget);
  });

  testWidgets('sending shows a spinner, then the link-sent message', (tester) async {
    final gateway = gatewayOf();
    final container = _scope(tester, gateway: gateway, loader: (_) async => [], gateSending: true);
    await tester.pumpWidget(_app(container, const LoginScreen()));

    await tester.enterText(find.byType(TextField), 'owner@warung.id');
    await tester.tap(find.byType(FilledButton));
    await tester.pump(); // AuthSending frame
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    gateway.gate!.complete(); // send resolves -> AuthLinkSent
    await tester.pumpAndSettle();
    // The message Text carries the email (the TextField also holds it).
    expect(
      find.byWidgetPredicate((w) => w is Text && (w.data ?? '').contains('owner@warung.id')),
      findsOneWidget,
    );
    expect(find.text('Gunakan email lain'), findsOneWidget);
  });

  testWidgets('send failure surfaces the error and re-enables the button', (tester) async {
    final gateway = gatewayOf();
    final container = _scope(tester, gateway: gateway, loader: (_) async => []);
    await tester.pumpWidget(_app(container, const LoginScreen()));

    await tester.enterText(find.byType(TextField), ' ');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Gagal masuk'), findsOneWidget);
    // The button is enabled again for another attempt.
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('gate: no membership lands on business setup', (tester) async {
    final gateway = gatewayOf();
    final container = _scope(tester, gateway: gateway, loader: (_) async => []);
    await tester.pumpWidget(_app(container, const AppRoot()));

    gateway.emitSignedIn('user-1');
    await tester.pumpAndSettle();
    expect(find.byType(BusinessSetupScreen), findsOneWidget);
    expect(find.text('Lengkapi data mitra'), findsOneWidget);
  });

  testWidgets('gate: memberships ready lands on home', (tester) async {
    final gateway = gatewayOf();
    final container = _scope(
      tester,
      gateway: gateway,
      loader: (_) async => [const BusinessMembership(businessId: 'biz-1', role: 'owner')],
    );
    await tester.pumpWidget(_app(container, const AppRoot()));

    gateway.emitSignedIn('user-1');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Antrean'), findsOneWidget);
  });
}
