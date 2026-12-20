// Call-log repository + providers (TASK-MOB-051). Production reads the
// existing `calls` table joined with visitors (RLS already scopes members to
// their business); demo mode serves deterministic Cedar St. Optical fixtures.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import 'call_log_models.dart';

abstract class CallLogRepository {
  /// The business's call log, newest first.
  Future<List<CallLogEntry>> calls(String businessId);
}

class SupabaseCallLogRepository implements CallLogRepository {
  SupabaseCallLogRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<CallLogEntry>> calls(String businessId) async {
    final rows = await _client
        .from('calls')
        .select('*, visitor:visitors(id, name, contact)')
        .eq('business_id', businessId)
        .order('requested_at', ascending: false)
        .limit(100);
    return [for (final r in rows) CallLogEntry.fromDbRow(Map<String, dynamic>.from(r as Map))];
  }
}

final callLogRepositoryProvider = Provider<CallLogRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoCallLogRepository(demo.store);
  return SupabaseCallLogRepository(Supabase.instance.client);
});

final callLogProvider = FutureProvider.autoDispose.family<List<CallLogEntry>, String>((
  ref,
  businessId,
) {
  return ref.watch(callLogRepositoryProvider).calls(businessId);
});

/// Reference clock for Today/Yesterday/weekday labels; overridable in tests
/// and goldens for deterministic date grouping.
final callLogNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);
