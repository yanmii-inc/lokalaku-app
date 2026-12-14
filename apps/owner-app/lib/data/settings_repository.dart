// Settings v1 data layer (TASK-MOB-009, PRD §6.11): auto-reply text +
// expected reply time (businesses.settings_json.profile), quick replies
// (own table, owner-managed here), blocked visitors, business deletion
// (§11). Team/on-duty schedule are M002 — not here.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import 'chat_models.dart';

abstract class SettingsRepository {
  /// Auto-reply text + expected reply minutes (settings_json.profile).
  Future<AutoReplySettings> loadAutoReply(String businessId);

  Future<void> saveAutoReply(String businessId, AutoReplySettings settings);

  Future<List<QuickReply>> quickReplies(String businessId);

  Future<void> addQuickReply(String businessId, QuickReply reply);

  Future<void> deleteQuickReply(String replyId);

  /// Visitors this business blocked, most recent first.
  Future<List<BlockedVisitor>> blockedVisitors(String businessId);

  Future<void> setVisitorBlocked(String visitorId, bool blocked);

  /// §11 business deletion (owner only; server-side cascade wipes business
  /// data). The last-owner warning is a UI concern (see settings screen).
  Future<void> deleteBusiness(String businessId);
}

class AutoReplySettings {
  const AutoReplySettings({this.autoreplyText = '', this.expectedReplyMinutes = 60});

  factory AutoReplySettings.fromProfile(Map<String, dynamic> profile) => AutoReplySettings(
    autoreplyText: (profile['autoreply_text'] ?? '') as String,
    expectedReplyMinutes: (profile['expected_reply_minutes'] ?? 60) as int,
  );

  final String autoreplyText;
  final int expectedReplyMinutes;
}

class BlockedVisitor {
  const BlockedVisitor({required this.id, required this.displayName, required this.blocked});

  factory BlockedVisitor.fromRow(Map<String, dynamic> row) => BlockedVisitor(
    id: row['id'] as String,
    displayName: (row['display_name'] ?? '') as String,
    blocked: (row['blocked'] ?? false) as bool,
  );

  final String id;
  final String displayName;
  final bool blocked;
}

class SupabaseSettingsRepository implements SettingsRepository {
  SupabaseSettingsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<AutoReplySettings> loadAutoReply(String businessId) async {
    final row = await _client
        .from('businesses')
        .select('settings_json')
        .eq('id', businessId)
        .single();
    final settings = Map<String, dynamic>.from((row['settings_json'] ?? const {}) as Map);
    return AutoReplySettings.fromProfile(
      Map<String, dynamic>.from((settings['profile'] ?? const {}) as Map),
    );
  }

  @override
  Future<void> saveAutoReply(String businessId, AutoReplySettings settings) async {
    // Read-modify-write keeps sibling namespaces (push) intact.
    final row = await _client
        .from('businesses')
        .select('settings_json')
        .eq('id', businessId)
        .single();
    final currentSettings = Map<String, dynamic>.from((row['settings_json'] ?? const {}) as Map);
    final profile = Map<String, dynamic>.from((currentSettings['profile'] ?? const {}) as Map);
    profile['autoreply_text'] = settings.autoreplyText;
    profile['expected_reply_minutes'] = settings.expectedReplyMinutes;
    await _client
        .from('businesses')
        .update({
          'settings_json': {...currentSettings, 'profile': profile},
        })
        .eq('id', businessId);
  }

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async {
    final rows = await _client
        .from('quick_replies')
        .select()
        .eq('business_id', businessId)
        .order('sort');
    return rows.map((r) => QuickReply.fromDbRow(Map<String, dynamic>.from(r as Map))).toList();
  }

  @override
  Future<void> addQuickReply(String businessId, QuickReply reply) async {
    final count = await _client
        .from('quick_replies')
        .select('id')
        .eq('business_id', businessId)
        .count();
    await _client.from('quick_replies').insert({
      'business_id': businessId,
      'label': reply.label,
      'body': reply.body,
      'sort': count,
    });
  }

  @override
  Future<void> deleteQuickReply(String replyId) =>
      _client.from('quick_replies').delete().eq('id', replyId);

  @override
  Future<List<BlockedVisitor>> blockedVisitors(String businessId) async {
    final rows = await _client
        .from('visitors')
        .select('id,display_name,blocked')
        .eq('business_id', businessId)
        .eq('blocked', true)
        .order('display_name');
    return rows.map((r) => BlockedVisitor.fromRow(Map<String, dynamic>.from(r as Map))).toList();
  }

  @override
  Future<void> setVisitorBlocked(String visitorId, bool blocked) =>
      _client.from('visitors').update({'blocked': blocked}).eq('id', visitorId);

  @override
  Future<void> deleteBusiness(String businessId) =>
      _client.from('businesses').delete().eq('id', businessId);
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoSettingsRepository(demo.store);
  return SupabaseSettingsRepository(Supabase.instance.client);
});
