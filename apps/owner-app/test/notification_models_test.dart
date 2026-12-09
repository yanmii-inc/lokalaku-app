// Unit tests for notification health models (TASK-MOB-008): OEM brand
// detection from messy manufacturer strings, health derivation, and the
// per-brand deep-link data (kept launchable without a live probe).
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalaku/data/notification_models.dart';

void main() {
  group('detectOemBrand', () {
    test('maps manufacturer families incl. sub-brands', () {
      expect(detectOemBrand('Xiaomi'), OemBrand.xiaomi);
      expect(detectOemBrand('Redmi'), OemBrand.xiaomi);
      expect(detectOemBrand('POCO'), OemBrand.xiaomi);
      expect(detectOemBrand('realme'), OemBrand.oppo);
      expect(detectOemBrand('OnePlus'), OemBrand.oppo);
      expect(detectOemBrand('vivo'), OemBrand.vivo);
      expect(detectOemBrand('iQOO'), OemBrand.vivo);
      expect(detectOemBrand('samsung'), OemBrand.samsung);
      expect(detectOemBrand('Google'), OemBrand.other);
      expect(detectOemBrand(''), OemBrand.other);
    });
  });

  group('NotificationHealth', () {
    DeviceProbe probe({
      bool supported = true,
      bool permission = true,
      bool battery = true,
      bool alarm = true,
      bool fullScreen = false,
      String brand = 'Xiaomi',
    }) =>
        DeviceProbe(
          supported: supported,
          brand: brand,
          model: '22127PN0CG',
          osVersion: '14',
          platform: 'android',
          permissionGranted: permission,
          batteryExempt: battery,
          exactAlarmAllowed: alarm,
          fullScreenAllowed: fullScreen,
        );

    test('healthy when every §6.8 check passes', () {
      final h = NotificationHealth(probe: probe());
      expect(h.isHealthy, isTrue);
      expect(h.isUnknown, isFalse);
    });

    test('each failing check breaks health; alarm OR full-screen suffices',
        () {
      expect(
          NotificationHealth(probe: probe(permission: false)).isHealthy,
          isFalse);
      expect(
          NotificationHealth(probe: probe(battery: false)).isHealthy, isFalse);
      // alarm off but full-screen on is fine; both off is not.
      expect(
        NotificationHealth(
                probe: probe(alarm: false, fullScreen: true))
            .isHealthy,
        isTrue,
      );
      expect(
        NotificationHealth(
                probe: probe(alarm: false, fullScreen: false))
            .isHealthy,
        isFalse,
      );
    });

    test('unknown (unsupported probe) is neither healthy nor alarming',
        () {
      final h = NotificationHealth(probe: probe(supported: false));
      expect(h.isUnknown, isTrue);
      expect(h.isHealthy, isFalse);
    });

    test('brand flows through the probe', () {
      expect(probe(brand: 'realme').oemBrand, OemBrand.oppo);
    });
  });

  group('guidanceActionsFor', () {
    test('Xiaomi gets autostart + battery-saver components', () {
      final g = guidanceActionsFor(OemBrand.xiaomi);
      expect(g.deepLinks, hasLength(2));
      expect(g.deepLinks.first.component,
          contains('com.miui.securitycenter'));
      expect(g.deepLinks.last.component, contains('com.miui.powerkeeper'));
      expect(g.deepLinks.first.action, isNull);
    });

    test('Oppo family covers ColorOS and legacy packages', () {
      final g = guidanceActionsFor(OemBrand.oppo);
      expect(g.deepLinks.first.component, contains('com.coloros.safecenter'));
      expect(g.deepLinks.last.component, contains('com.oppo.safe'));
    });

    test('Vivo gets the background-startup manager', () {
      expect(guidanceActionsFor(OemBrand.vivo).deepLinks.single.component,
          contains('com.vivo.permissionmanager'));
    });

    test('Samsung/other fall back to the stable app-details action', () {
      for (final brand in [OemBrand.samsung, OemBrand.other]) {
        final g = guidanceActionsFor(brand);
        expect(g.deepLinks.single.action,
            'android.settings.APPLICATION_DETAILS_SETTINGS');
        expect(g.deepLinks.single.component, isNull);
      }
    });
  });
}
