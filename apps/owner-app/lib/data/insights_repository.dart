// Insights (light) data layer (TASK-MOB-009, PRD §6.10). Numbers come from
// the insights_week RPC (migration 48), the member-gated wrapper over the
// TASK-BACK-008 read models.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';

abstract class InsightsRepository {
  Future<WeeklyInsights> load(String businessId);
}

class WeeklyInsights {
  const WeeklyInsights({
    required this.pageViews,
    required this.chatsOpened,
    required this.visitorMessages,
    required this.leadsCaptured,
    required this.unanswered,
    required this.avgFirstReplySeconds,
  });

  factory WeeklyInsights.fromJson(Map<String, dynamic> j) => WeeklyInsights(
    pageViews: (j['page_views'] ?? 0) as int,
    chatsOpened: (j['chats_opened'] ?? 0) as int,
    visitorMessages: (j['visitor_messages'] ?? 0) as int,
    leadsCaptured: (j['leads_captured'] ?? 0) as int,
    unanswered: (j['unanswered'] ?? 0) as int,
    avgFirstReplySeconds: ((j['first_reply'] as Map? ?? const {})['avg_seconds'] ?? 0) as int,
  );

  final int pageViews;
  final int chatsOpened;
  final int visitorMessages;
  final int leadsCaptured;
  final int unanswered;
  final int avgFirstReplySeconds;

  bool get isEmpty =>
      pageViews == 0 &&
      chatsOpened == 0 &&
      visitorMessages == 0 &&
      leadsCaptured == 0 &&
      unanswered == 0;
}

class RustInsightsRepository implements InsightsRepository {
  RustInsightsRepository(this._api);

  final RustApiClient _api;

  @override
  Future<WeeklyInsights> load(String businessId) async {
    final response = await _api.get('/businesses/$businessId/insights/weekly');
    final value = response['insights'];
    return WeeklyInsights.fromJson(value is Map ? Map<String, dynamic>.from(value) : response);
  }
}

final insightsRepositoryProvider = Provider<InsightsRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoInsightsRepository(demo.store);
  final api = ref.watch(rustApiClientProvider);
  return api == null ? const UnavailableInsightsRepository() : RustInsightsRepository(api);
});

class UnavailableInsightsRepository implements InsightsRepository {
  const UnavailableInsightsRepository();

  @override
  Future<WeeklyInsights> load(String businessId) => throw StateError('Insights API is unavailable');
}

/// Weekly digest provider (autoDispose family).
final weeklyInsightsProvider = FutureProvider.autoDispose.family<WeeklyInsights, String>((
  ref,
  businessId,
) {
  return ref.watch(insightsRepositoryProvider).load(businessId);
});

/// Sentence-level digest summary (§6.10 AC2) — pure function so it is
/// unit-testable; localized templates live in the arb files.
String digestKey(WeeklyInsights w) {
  if (w.isEmpty) return 'digest_quiet';
  if (w.unanswered > 0) return 'digest_unanswered';
  if (w.visitorMessages > 0) return 'digest_messages';
  return 'digest_visitors';
}
