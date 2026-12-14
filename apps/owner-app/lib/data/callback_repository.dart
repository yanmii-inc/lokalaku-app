// Callback inbox + contact settings data layer (TASK-MOB-013, PRD §6.7/§6.2).
// The callbacks table landed with the core schema and was wired into the
// alert machinery by migration 53: RLS lets business members read their own
// rows and update exactly (status, handled_at, handled_by_user_id). Realtime
// is NOT published for callbacks (migration 45 lists only messages +
// conversations), so handled-state sync rides on FCM callback_* pushes (see
// callbackPushBusProvider) plus pull-to-refresh / app-resume refetches.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../services/push_router.dart';

// ===== Phone helpers (shared by the editor validation + wa.me links) =====

/// Digits only — what wa.me needs after the host.
String phoneDigits(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

/// Validation-lite (TASK-MOB-013 AC2): digits, spaces, + and - only,
/// 7-20 characters once separators are stripped.
bool isValidContactNumber(String value) {
  final stripped = value.replaceAll(RegExp(r'[\s+\-]'), '');
  if (stripped.length < 7 || stripped.length > 20) return false;
  return RegExp(r'^[0-9\s+\-]+$').hasMatch(value);
}

// ===== Models =====

/// status matches the `callback_status` enum: new | handled.
class Callback {
  const Callback({
    required this.id,
    required this.businessId,
    required this.name,
    required this.phone,
    required this.status,
    this.visitorId,
    this.note,
    this.createdAt,
    this.handledAt,
    this.handledByUserId,
  });

  factory Callback.fromDbRow(Map<String, dynamic> row) => Callback(
    id: row['id'] as String,
    businessId: row['business_id'] as String,
    visitorId: row['visitor_id'] as String?,
    name: (row['name'] ?? '') as String,
    phone: (row['phone'] ?? '') as String,
    note: row['note'] as String?,
    status: (row['status'] ?? 'new') as String,
    createdAt: row['created_at'] == null
        ? null
        : DateTime.parse(row['created_at'] as String).toUtc(),
    handledAt: row['handled_at'] == null
        ? null
        : DateTime.parse(row['handled_at'] as String).toUtc(),
    handledByUserId: row['handled_by_user_id'] as String?,
  );

  final String id;
  final String businessId;
  final String? visitorId;
  final String name;
  final String phone;
  final String? note;
  final String status;
  final DateTime? createdAt;
  final DateTime? handledAt;
  final String? handledByUserId;

  bool get isNew => status == 'new';

  Callback withHandled({required String userId, required DateTime at}) => Callback(
    id: id,
    businessId: businessId,
    visitorId: visitorId,
    name: name,
    phone: phone,
    note: note,
    status: 'handled',
    createdAt: createdAt,
    handledAt: at,
    handledByUserId: userId,
  );

  @override
  bool operator ==(Object other) =>
      other is Callback &&
      other.id == id &&
      other.businessId == businessId &&
      other.visitorId == visitorId &&
      other.name == name &&
      other.phone == phone &&
      other.note == note &&
      other.status == status &&
      other.createdAt == createdAt &&
      other.handledAt == handledAt &&
      other.handledByUserId == handledByUserId;

  @override
  int get hashCode => Object.hash(
    id,
    businessId,
    visitorId,
    name,
    phone,
    note,
    status,
    createdAt,
    handledAt,
    handledByUserId,
  );
}

/// The owner-editable §6.2 contact options: numbers in their own columns
/// (`businesses.whatsapp` / `businesses.contact_phone`, stored as entered),
/// the two site toggles under `settings_json.chat` — the same namespace the
/// site widget reads (expected_reply_minutes etc., migration 30) — plus the
/// owner's optional WhatsApp prefill text.
class ContactSettings {
  const ContactSettings({
    this.whatsapp = '',
    this.contactPhone = '',
    this.whatsappEnabled = false,
    this.telEnabled = false,
    this.whatsappPrefill = '',
  });

  factory ContactSettings.fromDbRow(Map<String, dynamic> row) {
    Map<String, dynamic> strMap(Object? v) =>
        v == null ? const {} : Map<String, dynamic>.from(v as Map);
    final chat = strMap(strMap(row['settings_json'])['chat']);
    return ContactSettings(
      whatsapp: (row['whatsapp'] ?? '') as String,
      contactPhone: (row['contact_phone'] ?? '') as String,
      whatsappEnabled: (chat['whatsapp_enabled'] ?? false) as bool,
      telEnabled: (chat['tel_enabled'] ?? false) as bool,
      whatsappPrefill: (chat['whatsapp_prefill'] ?? '') as String,
    );
  }

  final String whatsapp;
  final String contactPhone;
  final bool whatsappEnabled;
  final bool telEnabled;
  final String whatsappPrefill;

  @override
  bool operator ==(Object other) =>
      other is ContactSettings &&
      other.whatsapp == whatsapp &&
      other.contactPhone == contactPhone &&
      other.whatsappEnabled == whatsappEnabled &&
      other.telEnabled == telEnabled &&
      other.whatsappPrefill == whatsappPrefill;

  @override
  int get hashCode =>
      Object.hash(whatsapp, contactPhone, whatsappEnabled, telEnabled, whatsappPrefill);
}

// ===== Repository =====

abstract class CallbackRepository {
  /// The business's callback requests, newest first.
  Future<List<Callback>> callbacks(String businessId);

  /// AC1 "Mark done": status='handled' + handled_at + handled_by_user_id —
  /// exactly the column set migration 53 grants to members.
  Future<void> markDone({required String callbackId, required String userId});

  Future<ContactSettings> loadContactSettings(String businessId);

  /// Numbers go to their columns; toggles merge into settings_json.chat
  /// read-modify-write so sibling namespaces (push, profile) survive.
  Future<void> saveContactSettings(String businessId, ContactSettings settings);
}

class SupabaseCallbackRepository implements CallbackRepository {
  SupabaseCallbackRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Callback>> callbacks(String businessId) async {
    final rows = await _client
        .from('callbacks')
        .select()
        .eq('business_id', businessId)
        .order('created_at', ascending: false)
        .limit(100);
    return [for (final r in rows) Callback.fromDbRow(Map<String, dynamic>.from(r as Map))];
  }

  @override
  Future<void> markDone({required String callbackId, required String userId}) async {
    await _client
        .from('callbacks')
        .update({
          'status': 'handled',
          'handled_at': DateTime.now().toUtc().toIso8601String(),
          'handled_by_user_id': userId,
        })
        .eq('id', callbackId);
  }

  @override
  Future<ContactSettings> loadContactSettings(String businessId) async {
    final row = await _client
        .from('businesses')
        .select('whatsapp, contact_phone, settings_json')
        .eq('id', businessId)
        .single();
    return ContactSettings.fromDbRow(Map<String, dynamic>.from(row as Map));
  }

  @override
  Future<void> saveContactSettings(String businessId, ContactSettings settings) async {
    final row = await _client
        .from('businesses')
        .select('settings_json')
        .eq('id', businessId)
        .single();
    final settingsJson = Map<String, dynamic>.from((row['settings_json'] ?? const {}) as Map);
    final chat = Map<String, dynamic>.from((settingsJson['chat'] ?? const {}) as Map);
    chat['whatsapp_enabled'] = settings.whatsappEnabled;
    chat['tel_enabled'] = settings.telEnabled;
    await _client
        .from('businesses')
        .update({
          'whatsapp': settings.whatsapp,
          'contact_phone': settings.contactPhone,
          'settings_json': {...settingsJson, 'chat': chat},
        })
        .eq('id', businessId);
  }
}

final callbackRepositoryProvider = Provider<CallbackRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoCallbackRepository(demo.store);
  return SupabaseCallbackRepository(Supabase.instance.client);
});

// ===== Providers =====

/// Broadcast bus fed by the FCM data-message listener. firebase_messaging
/// itself arrives with OPS-004; until then tests (and the future bootstrap)
/// call [StreamController.add] with payloads parsed by AppPush.fromData.
final callbackPushBusProvider = Provider<StreamController<AppPush>>((ref) {
  final controller = StreamController<AppPush>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

/// Callback list (newest first). AC3: `callbacks` is not in the realtime
/// publication, so a member's view stays fresh via (a) callback_* pushes —
/// each matching push invalidates this provider — (b) pull-to-refresh and
/// (c) refetch on app resume (InboxScreen's lifecycle observer).
final callbacksProvider = FutureProvider.autoDispose.family<List<Callback>, String>((
  ref,
  businessId,
) async {
  final bus = ref.watch(callbackPushBusProvider);
  final sub = bus.stream.listen((push) {
    if (push is! CallbackPush) return;
    if (push.businessId == null || push.businessId == businessId) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(sub.cancel);
  return ref.watch(callbackRepositoryProvider).callbacks(businessId);
});

/// The owner's contact settings (numbers + toggles + prefill), read once
/// per business for the callback actions and the profile editor section.
final contactSettingsProvider = FutureProvider.autoDispose.family<ContactSettings, String>((
  ref,
  businessId,
) {
  return ref.watch(callbackRepositoryProvider).loadContactSettings(businessId);
});
