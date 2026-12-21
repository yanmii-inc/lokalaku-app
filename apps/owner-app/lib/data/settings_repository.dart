// Settings v1 data layer (TASK-MOB-009, PRD §6.11): auto-reply text +
// expected reply time (businesses.settings_json.profile), quick replies
// (own table, owner-managed here), blocked visitors, business deletion
// (§11). Team/on-duty schedule are M002 — not here.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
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

class RustSettingsRepository implements SettingsRepository {
  RustSettingsRepository(this._api);

  final RustApiClient _api;

  @override
  Future<AutoReplySettings> loadAutoReply(String businessId) async {
    final response = await _api.get('/businesses/$businessId/settings/auto-reply');
    final value = response['settings'];
    return AutoReplySettings.fromProfile(
      value is Map ? Map<String, dynamic>.from(value) : response,
    );
  }

  @override
  Future<void> saveAutoReply(String businessId, AutoReplySettings settings) async {
    await _api.patch(
      '/businesses/$businessId/settings/auto-reply',
      body: {
        'autoreply_text': settings.autoreplyText,
        'expected_reply_minutes': settings.expectedReplyMinutes,
      },
    );
  }

  @override
  Future<List<QuickReply>> quickReplies(String businessId) async {
    final response = await _api.get('/businesses/$businessId/quick-replies');
    return [
      for (final row in (response['quick_replies'] as List<dynamic>? ?? const []))
        QuickReply.fromDbRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> addQuickReply(String businessId, QuickReply reply) async {
    await _api.post(
      '/businesses/$businessId/quick-replies',
      body: {'label': reply.label, 'body': reply.body, 'sort': reply.sort},
    );
  }

  @override
  Future<void> deleteQuickReply(String replyId) async => _api.delete('/quick-replies/$replyId');

  @override
  Future<List<BlockedVisitor>> blockedVisitors(String businessId) async {
    final response = await _api.get('/businesses/$businessId/blocked-visitors');
    return [
      for (final row in (response['visitors'] as List<dynamic>? ?? const []))
        BlockedVisitor.fromRow(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> setVisitorBlocked(String visitorId, bool blocked) async =>
      _api.patch('/visitors/$visitorId', body: {'blocked': blocked});

  @override
  Future<void> deleteBusiness(String businessId) async => _api.delete('/businesses/$businessId');
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoSettingsRepository(demo.store);
  final api = ref.watch(rustApiClientProvider);
  return api == null ? const UnavailableSettingsRepository() : RustSettingsRepository(api);
});

class UnavailableSettingsRepository implements SettingsRepository {
  const UnavailableSettingsRepository();

  StateError get _error => StateError('Settings API is unavailable');

  @override
  Future<AutoReplySettings> loadAutoReply(String businessId) => Future.error(_error);
  @override
  Future<void> saveAutoReply(String businessId, AutoReplySettings settings) => Future.error(_error);
  @override
  Future<List<QuickReply>> quickReplies(String businessId) => Future.error(_error);
  @override
  Future<void> addQuickReply(String businessId, QuickReply reply) => Future.error(_error);
  @override
  Future<void> deleteQuickReply(String replyId) => Future.error(_error);
  @override
  Future<List<BlockedVisitor>> blockedVisitors(String businessId) => Future.error(_error);
  @override
  Future<void> setVisitorBlocked(String visitorId, bool blocked) => Future.error(_error);
  @override
  Future<void> deleteBusiness(String businessId) => Future.error(_error);
}
