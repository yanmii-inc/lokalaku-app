// Map pin picker (TASK-MOB-003 AC2). flutter_map does not deliver tap
// gestures in the widget-test environment (verified against a bare map),
// so the tap-to-drop step is covered by manual QA; these tests cover what
// is meaningful here: the confirm handshake and the disabled state.
// Network tiles simply fail to render in tests — the pin logic does not
// depend on them.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/l10n/app_localizations.dart';
import 'package:lokalaku/screens/map_pin_picker.dart';

Future<MapPinResult?> openAndConfirm(
  WidgetTester tester, {
  double? lat,
  double? lng,
}) async {
  MapPinResult? result;
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (ctx) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              result = await Navigator.push<MapPinResult>(
                ctx,
                MaterialPageRoute(
                  builder: (_) => MapPinPickerScreen(
                      initialLat: lat, initialLng: lng),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.check));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('confirm pops the current pin back to the caller',
      (tester) async {
    final result = await openAndConfirm(tester, lat: -6.35, lng: 106.85);
    expect(result, isNotNull);
    expect(result!.lat, -6.35);
    expect(result.lng, 106.85);
  });

  testWidgets('confirm is disabled until a pin exists', (tester) async {
    final result = await openAndConfirm(tester);
    expect(result, isNull); // disabled button: no pop happened
    expect(find.byType(MapPinPickerScreen), findsOneWidget);
    final button = tester.widget<FilledButton>(find.ancestor(
      of: find.byIcon(Icons.check),
      matching: find.byType(FilledButton),
    ));
    expect(button.onPressed, isNull);
  });
}
