// Notification health models (TASK-MOB-008, PRD §6.8): device probe
// snapshot, derived health, and OEM guidance data. Deep links are data —
// launching them is the probe implementation's job (plugin wiring lands
// with TASK-OPS-004's Firebase project).

/// OEM families the §6.8 guidance covers. Detection is lowercase
/// substring-based: manufacturers publish messy brand strings
/// (Redmi/Poco are Xiaomi; Realme/OnePlus are Oppo's ColorOS family).
enum OemBrand { xiaomi, oppo, vivo, samsung, other }

OemBrand detectOemBrand(String brand) {
  final b = brand.toLowerCase().trim();
  if (b.isEmpty) return OemBrand.other;
  if (b.contains('xiaomi') || b.contains('redmi') || b.contains('poco')) {
    return OemBrand.xiaomi;
  }
  if (b.contains('oppo') || b.contains('realme') || b.contains('oneplus')) {
    return OemBrand.oppo;
  }
  if (b.contains('vivo') || b.contains('iqoo')) return OemBrand.vivo;
  if (b.contains('samsung')) return OemBrand.samsung;
  return OemBrand.other;
}

/// One launchable target (Android intent, deliberately inert data here).
class OemAction {
  const OemAction({this.action, this.component});

  /// android.settings.* action; null when launched by component only.
  final String? action;

  /// "package/activity.class" explicit component (OEM battery/autostart UIs
  /// are usually not exported under an action).
  final String? component;
}

OemGuidanceActions guidanceActionsFor(OemBrand brand) {
  switch (brand) {
    case OemBrand.xiaomi:
      return const OemGuidanceActions(deepLinks: [
        OemAction(
            component:
                'com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity'),
        OemAction(
            component:
                'com.miui.powerkeeper/com.miui.powerkeeper.ui.HiddenAppsConfigActivity'),
      ]);
    case OemBrand.oppo:
      return const OemGuidanceActions(deepLinks: [
        OemAction(
            component:
                'com.coloros.safecenter/com.coloros.safecenter.permission.startup.StartupAppListActivity'),
        OemAction(
            component:
                'com.oppo.safe/com.oppo.safe.permission.startup.StartupAppListActivity'),
      ]);
    case OemBrand.vivo:
      return const OemGuidanceActions(deepLinks: [
        OemAction(
            component:
                'com.vivo.permissionmanager/com.vivo.permissionmanager.activity.BgStartUpManagerActivity'),
      ]);
    case OemBrand.samsung:
      // Sleeping-apps deep links vary across One UI versions; the app
      // details page is the stable entry point.
      return const OemGuidanceActions(deepLinks: [
        OemAction(action: 'android.settings.APPLICATION_DETAILS_SETTINGS'),
      ]);
    case OemBrand.other:
      return const OemGuidanceActions(deepLinks: [
        OemAction(action: 'android.settings.APPLICATION_DETAILS_SETTINGS'),
      ]);
  }
}

class OemGuidanceActions {
  const OemGuidanceActions({required this.deepLinks});

  final List<OemAction> deepLinks;
}

/// What the platform probe reports (plugin-backed impl pending OPS-004).
class DeviceProbe {
  const DeviceProbe({
    required this.supported,
    required this.brand,
    required this.model,
    required this.osVersion,
    required this.platform,
    this.permissionGranted = false,
    this.batteryExempt = false,
    this.exactAlarmAllowed = false,
    this.fullScreenAllowed = false,
  });

  /// False when no probe implementation is wired yet (health shows
  /// "unknown" states and the home warning stays quiet).
  final bool supported;
  final String brand;
  final String model;
  final String osVersion;
  final String platform;
  final bool permissionGranted;
  final bool batteryExempt;
  final bool exactAlarmAllowed;
  final bool fullScreenAllowed;

  OemBrand get oemBrand => detectOemBrand(brand);
}

/// Probe snapshot + server-known receipt state.
class NotificationHealth {
  const NotificationHealth({required this.probe, this.lastPushOkAt});

  final DeviceProbe probe;
  final DateTime? lastPushOkAt;

  /// §6.8: every one of these must hold for reachability to be real.
  bool get isHealthy =>
      probe.supported &&
      probe.permissionGranted &&
      probe.batteryExempt &&
      (probe.exactAlarmAllowed || probe.fullScreenAllowed);

  bool get isUnknown => !probe.supported;
}
