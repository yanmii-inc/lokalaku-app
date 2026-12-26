// Owner profile editor (TASK-MOB-003): structured columns + the
// settings_json.profile namespace persist through ProfileRepository (AC1);
// the pin picker keeps lat/lng interactive (AC2); hours, services, contact
// toggles and auto-reply map to the §6.2 fields; unsaved changes get a
// PopScope confirm (AC6). TASK-MOB-013 adds the §6.7/§6.2 WhatsApp + tel
// numbers (own columns) and their site toggles (settings_json.chat) to the
// contact section, with validation-lite on save.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/callback_repository.dart';
import '../data/profile_models.dart';
import '../data/profile_repository.dart';
import '../data/publish_repository.dart';
import '../design_system/design_system.dart';
import '../features/publish/publish_controller.dart';
import '../l10n/app_localizations.dart';
import '../providers/config_provider.dart';
import 'photos_screen.dart';
import 'map_pin_picker.dart';

/// Fixed category list (§6.2): labels are stored verbatim in the category
/// column and reused by the site template's JSON-LD.
const kBusinessCategories = [
  'Makanan & Minuman',
  'Retail & Toko',
  'Jasa & Servis',
  'Fashion & Aksesoris',
  'Kesehatan & Kecantikan',
  'Elektronik & Gadget',
  'Otomotif',
  'Lainnya',
];

final _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

class ProfileEditorScreen extends ConsumerStatefulWidget {
  const ProfileEditorScreen({super.key, required this.businessId});

  final String businessId;

  @override
  ConsumerState<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends ConsumerState<ProfileEditorScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _holidayNote = TextEditingController();
  final _autoreply = TextEditingController();
  final _minutes = TextEditingController(text: '60');
  final _whatsapp = TextEditingController();
  final _contactPhone = TextEditingController();
  final _svcName = <TextEditingController>[];
  final _svcPrice = <TextEditingController>[];
  final _svcNote = <TextEditingController>[];

  BusinessProfile? _initial;
  String _category = '';
  String _timezone = 'Asia/Jakarta';
  double? _lat;
  double? _lng;
  final List<OpeningHour> _hours = [];
  bool _webChat = true;
  bool _voiceCall = true;
  bool _callback = true;
  bool _whatsappEnabled = false;
  bool _telEnabled = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Controllers only rebuild the TextField tree on edit, not this State —
  /// without a rebuild PopScope.canPop goes stale and system back would
  /// silently discard edits. Every edit therefore refreshes the scope.
  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  /// Keep legacy values outside the fixed §6.2 list (e.g. "Coffee shop")
  /// selectable so DropdownButton always has exactly one matching item.
  List<String> get _categoryOptions => [
    ...kBusinessCategories,
    if (_category.isNotEmpty && !kBusinessCategories.contains(_category)) _category,
  ];

  Future<void> _load() async {
    try {
      final profile = await ref.read(profileRepositoryProvider).load(widget.businessId);
      if (!mounted) return;
      _populate(profile);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  void _populate(BusinessProfile p) {
    _name.text = p.name;
    _description.text = p.description;
    _address.text = p.address;
    _holidayNote.text = p.holidayNote;
    _autoreply.text = p.autoreplyText;
    _minutes.text = '${p.expectedReplyMinutes}';
    _whatsapp.text = p.whatsapp;
    _contactPhone.text = p.contactPhone;
    for (final s in p.services) {
      _svcName.add(TextEditingController(text: s.name));
      _svcPrice.add(TextEditingController(text: s.price));
      _svcNote.add(TextEditingController(text: s.note));
    }
    for (final c in [
      _name,
      _description,
      _address,
      _holidayNote,
      _autoreply,
      _minutes,
      _whatsapp,
      _contactPhone,
      ..._svcName,
      ..._svcPrice,
      ..._svcNote,
    ]) {
      c.addListener(_onFormChanged);
    }
    setState(() {
      _initial = p;
      _category = p.category;
      _timezone = p.timezone;
      _lat = p.lat;
      _lng = p.lng;
      _hours
        ..clear()
        ..addAll(p.hours);
      _webChat = p.contact.webChat;
      _voiceCall = p.contact.voiceCall;
      _callback = p.contact.requestCallback;
      _whatsappEnabled = p.whatsappEnabled;
      _telEnabled = p.telEnabled;
      _loading = false;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _description,
      _address,
      _holidayNote,
      _autoreply,
      _minutes,
      _whatsapp,
      _contactPhone,
    ]) {
      c.dispose();
    }
    for (final c in [..._svcName, ..._svcPrice, ..._svcNote]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Snapshot of the form; compared against [_initial] for dirty tracking
  /// and sent to the repository on save.
  BusinessProfile _collect() => BusinessProfile(
    slug: _initial?.slug ?? '',
    name: _name.text,
    category: _category,
    description: _description.text,
    address: _address.text,
    lat: _lat,
    lng: _lng,
    timezone: _timezone,
    hours: List.of(_hours),
    holidayNote: _holidayNote.text,
    services: [
      for (var i = 0; i < _svcName.length; i++)
        ServiceItem(
          name: _svcName[i].text,
          price: _svcPrice[i].text,
          note: _svcNote[i].text,
          sort: i,
        ),
    ],
    contact: ContactOptions(
      webChat: _webChat,
      voiceCall: _voiceCall,
      requestCallback: _callback,
      // Hidden M002 fields pass through unmodified.
      whatsappNumber: _initial?.contact.whatsappNumber ?? '',
      telNumber: _initial?.contact.telNumber ?? '',
    ),
    autoreplyText: _autoreply.text,
    expectedReplyMinutes:
        int.tryParse(_minutes.text.trim()) ?? _initial?.expectedReplyMinutes ?? 60,
    whatsapp: _whatsapp.text.trim(),
    contactPhone: _contactPhone.text.trim(),
    whatsappEnabled: _whatsappEnabled,
    telEnabled: _telEnabled,
  );

  bool get _dirty {
    final initial = _initial;
    return initial != null && _collect() != initial;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_name.text.trim().isEmpty) {
      _snack(l10n.businessNameRequired);
      return;
    }
    for (final h in _hours) {
      if (!_timePattern.hasMatch(h.open) || !_timePattern.hasMatch(h.close)) {
        _snack(l10n.timeInvalid);
        return;
      }
    }
    final minutes = int.tryParse(_minutes.text.trim());
    if (minutes == null || minutes < 1 || minutes > 480) {
      _snack(l10n.minutesInvalid);
      return;
    }
    // TASK-MOB-013 AC2 validation-lite: digits/spaces/+/- only, 7-20 chars
    // stripped; wa.me additionally needs >= 8 digits; an enabled toggle
    // without its number would render a dead button on the site.
    final wa = _whatsapp.text.trim();
    final tel = _contactPhone.text.trim();
    if (wa.isNotEmpty && !isValidContactNumber(wa) ||
        tel.isNotEmpty && !isValidContactNumber(tel)) {
      _snack(l10n.contactPhoneInvalid);
      return;
    }
    if (_whatsappEnabled) {
      if (wa.isEmpty) {
        _snack(l10n.whatsappNumberRequired);
        return;
      }
      if (phoneDigits(wa).length < 8) {
        _snack(l10n.whatsappDigitsInvalid);
        return;
      }
    }
    if (_telEnabled && tel.isEmpty) {
      _snack(l10n.telNumberRequired);
      return;
    }
    setState(() => _saving = true);
    try {
      final collected = _collect();
      await ref.read(profileRepositoryProvider).save(widget.businessId, collected);
      ref.invalidate(siteStateProvider(widget.businessId));
      SiteState? site;
      try {
        site = await ref.read(publishRepositoryProvider).load(widget.businessId);
      } catch (_) {
        site = null;
      }
      if (!mounted) return;
      setState(() {
        _initial = collected;
        _saving = false;
      });
      final endpoints = ref.read(configProvider).valueOrNull?.endpoints;
      final url = (site?.isPublished ?? false)
          ? resolveSiteUrl(site, _initial?.slug, endpoints)
          : null;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.saved),
            action: url == null
                ? null
                : SnackBarAction(
                    label: l10n.viewSite,
                    onPressed: () => ref.read(siteUrlLauncherProvider)(url),
                  ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('$e');
    }
  }

  void _snack(String message) {
    final messenger = ScaffoldMessenger.of(context);
    // Replace, not queue — a validation message must not wait 4s behind
    // the previous one.
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPin() async {
    final result = await Navigator.of(context).push<MapPinResult>(
      MaterialPageRoute(
        builder: (_) => MapPinPickerScreen(initialLat: _lat, initialLng: _lng),
      ),
    );
    if (result != null) {
      setState(() {
        _lat = result.lat;
        _lng = result.lng;
      });
    }
  }

  void _toggleDay(int day, bool on) {
    setState(() {
      if (on) {
        _hours
          ..removeWhere((h) => h.day == day)
          ..add(OpeningHour(day: day, open: '08:00', close: '17:00'))
          ..sort((a, b) => a.day.compareTo(b.day));
      } else {
        _hours.removeWhere((h) => h.day == day);
      }
    });
  }

  Future<void> _pickTime(int day, {required bool open}) async {
    final entry = _hours.firstWhere((h) => h.day == day);
    final parts = (open ? entry.open : entry.close).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 8,
        minute: int.tryParse(parts[1]) ?? 0,
      ),
    );
    if (picked == null) return;
    final t =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _hours.removeWhere((h) => h.day == day);
      _hours.add(
        open
            ? OpeningHour(day: day, open: t, close: entry.close)
            : OpeningHour(day: day, open: entry.open, close: t),
      );
      _hours.sort((a, b) => a.day.compareTo(b.day));
    });
  }

  void _addService() {
    setState(() {
      final name = TextEditingController();
      final price = TextEditingController();
      final note = TextEditingController();
      _svcName.add(name);
      _svcPrice.add(price);
      _svcNote.add(note);
      for (final c in [name, price, note]) {
        c.addListener(_onFormChanged);
      }
    });
  }

  void _removeService(int i) {
    setState(() {
      _svcName.removeAt(i).dispose();
      _svcPrice.removeAt(i).dispose();
      _svcNote.removeAt(i).dispose();
    });
  }

  Future<bool> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context)!;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.unsavedTitle),
        content: Text(l10n.unsavedBody),
        actions: [
          TextButton(
            key: const Key('editor-stay'),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.stay),
          ),
          TextButton(
            key: const Key('editor-discard'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: Center(
          child: AppEmptyState(
            key: const Key('editor-error'),
            counterlineIcon: CounterlineIcons.store,
            title: l10n.error,
            message: _error,
            action: AppSecondaryButton(
              key: const Key('editor-retry'),
              label: l10n.retry,
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _load();
              },
            ),
          ),
        ),
      );
    }
    final navigator = Navigator.of(context);
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !_dirty) return;
        if (await _confirmDiscard() && mounted) {
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        // SingleChildScrollView (not ListView) so every child stays built —
        // tests assert against below-the-fold sections directly.
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppSurface(
            key: const Key('editor-form-card'),
            radius: AppRadii.xxl,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _section(l10n.businessName),
                TextField(
                  key: const Key('editor-name'),
                  controller: _name,
                  decoration: InputDecoration(hintText: l10n.businessName),
                ),
                const SizedBox(height: 12),
                _section(l10n.category),
                DropdownButtonFormField<String>(
                  key: const Key('editor-category'),
                  initialValue: _category.isEmpty ? null : _category,
                  hint: Text(l10n.category),
                  items: [
                    for (final c in _categoryOptions) DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => setState(() => _category = v ?? ''),
                ),
                const SizedBox(height: 12),
                _section(l10n.description),
                TextField(controller: _description, maxLines: 3),
                const SizedBox(height: 12),
                _section(l10n.address),
                TextField(key: const Key('editor-address'), controller: _address, maxLines: 2),
                const SizedBox(height: 8),
                AppSecondaryButton(
                  key: const Key('editor-pin'),
                  expand: true,
                  onPressed: _pickPin,
                  icon: Icons.place,
                  label: _lat != null && _lng != null
                      ? l10n.pinSet(_lat!.toStringAsFixed(5), _lng!.toStringAsFixed(5))
                      : l10n.setPin,
                ),
                const SizedBox(height: 12),
                _section(l10n.timezoneLabel),
                DropdownButtonFormField<String>(
                  key: const Key('editor-timezone'),
                  initialValue: _timezone,
                  items: const [
                    DropdownMenuItem(value: 'Asia/Jakarta', child: Text('WIB — Asia/Jakarta')),
                    DropdownMenuItem(value: 'Asia/Makassar', child: Text('WITA — Asia/Makassar')),
                    DropdownMenuItem(value: 'Asia/Jayapura', child: Text('WIT — Asia/Jayapura')),
                  ],
                  onChanged: (v) => setState(() => _timezone = v ?? 'Asia/Jakarta'),
                ),
                const SizedBox(height: 12),
                _section(l10n.hoursTitle),
                // Monday-first display; day index stays 0=Sunday (§8.3).
                for (final day in const [1, 2, 3, 4, 5, 6, 0]) _hourRow(day),
                TextField(
                  controller: _holidayNote,
                  decoration: InputDecoration(labelText: l10n.holidayNote),
                ),
                const SizedBox(height: 12),
                _section(l10n.servicesTitle),
                for (var i = 0; i < _svcName.length; i++) _serviceRow(i),
                AppSecondaryButton(
                  key: const Key('editor-add-service'),
                  onPressed: _addService,
                  icon: Icons.add,
                  label: l10n.addService,
                ),
                const SizedBox(height: 12),
                _section(l10n.photosTitle),
                AppPillButton(
                  key: const Key('editor-photos'),
                  expand: true,
                  icon: Icons.photo_library_outlined,
                  label: l10n.photosTitle,
                  onPressed: () => pushAppDetail<void>(
                    context,
                    (_) => PhotosScreen(businessId: widget.businessId),
                  ),
                ),
                const SizedBox(height: 12),
                _section(l10n.contactTitle),
                SwitchListTile(
                  key: const Key('editor-webchat'),
                  title: Text(l10n.webChat),
                  value: _webChat,
                  onChanged: (v) => setState(() => _webChat = v),
                ),
                SwitchListTile(
                  key: const Key('editor-voicecall'),
                  title: Text(l10n.voiceCall),
                  value: _voiceCall,
                  onChanged: (v) => setState(() => _voiceCall = v),
                ),
                SwitchListTile(
                  key: const Key('editor-callback'),
                  title: Text(l10n.requestCallback),
                  value: _callback,
                  onChanged: (v) => setState(() => _callback = v),
                ),
                TextField(
                  key: const Key('editor-whatsapp'),
                  controller: _whatsapp,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: l10n.contactWhatsappLabel),
                ),
                TextField(
                  key: const Key('editor-tel'),
                  controller: _contactPhone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: l10n.contactTelLabel),
                ),
                SwitchListTile(
                  key: const Key('editor-whatsapp-enabled'),
                  title: Text(l10n.contactWhatsappEnabled),
                  value: _whatsappEnabled,
                  onChanged: (v) => setState(() => _whatsappEnabled = v),
                ),
                SwitchListTile(
                  key: const Key('editor-tel-enabled'),
                  title: Text(l10n.contactTelEnabled),
                  value: _telEnabled,
                  onChanged: (v) => setState(() => _telEnabled = v),
                ),
                const SizedBox(height: 12),
                _section(l10n.autoreply),
                TextField(key: const Key('editor-autoreply'), controller: _autoreply, maxLines: 3),
                TextField(
                  key: const Key('editor-minutes'),
                  controller: _minutes,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.expectedReply),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppPrimaryButton(
                  key: const Key('editor-save'),
                  label: l10n.save,
                  loading: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: AppTypography.titleMd.copyWith(color: context.counterlineColors.onSurface),
          ),
        ),
      ],
    ),
  );

  Widget _hourRow(int day) {
    final localeName = Localizations.localeOf(context).toLanguageTag();
    // 2024-01-07 was a Sunday: day index 0=Sunday..6=Saturday.
    final label = DateFormat.E(localeName).format(DateTime(2024, 1, 7 + day));
    OpeningHour? entry;
    for (final h in _hours) {
      if (h.day == day) entry = h;
    }
    return Row(
      children: [
        SizedBox(width: 48, child: Text(label)),
        Switch(
          key: Key('editor-day-$day'),
          value: entry != null,
          onChanged: (v) => _toggleDay(day, v),
        ),
        Expanded(
          child: entry == null
              ? const SizedBox.shrink()
              : Row(
                  children: [
                    TextButton(
                      key: Key('editor-open-$day'),
                      onPressed: () => _pickTime(day, open: true),
                      child: Text(entry.open),
                    ),
                    const Text('-'),
                    TextButton(
                      key: Key('editor-close-$day'),
                      onPressed: () => _pickTime(day, open: false),
                      child: Text(entry.close),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _serviceRow(int i) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      key: Key('editor-service-$i'),
      children: [
        Expanded(
          child: TextField(
            controller: _svcName[i],
            decoration: InputDecoration(labelText: l10n.serviceName),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _svcPrice[i],
            decoration: InputDecoration(labelText: l10n.servicePrice),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _svcNote[i],
            decoration: InputDecoration(labelText: l10n.serviceNote),
          ),
        ),
        IconButton(
          key: Key('editor-remove-service-$i'),
          onPressed: () => _removeService(i),
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    );
  }
}
