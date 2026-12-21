// Call-log repository + providers (TASK-MOB-051). Production reads the
// existing `calls` table joined with visitors (RLS already scopes members to
// their business); demo mode serves deterministic Cedar St. Optical fixtures.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
import 'call_log_models.dart';

abstract class CallLogRepository {
  /// The business's call log, newest first.
  Future<List<CallLogEntry>> calls(String businessId);
}

class RustCallLogRepository implements CallLogRepository {
  RustCallLogRepository(this._api);

  final RustApiClient _api;

  @override
  Future<List<CallLogEntry>> calls(String businessId) async {
    final response = await _api.get('/businesses/$businessId/calls');
    final rows = response['calls'] as List<dynamic>? ?? const [];
    return [for (final row in rows) CallLogEntry.fromDbRow(Map<String, dynamic>.from(row as Map))];
  }
}

final callLogRepositoryProvider = Provider<CallLogRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoCallLogRepository(demo.store);
  final api = ref.watch(rustApiClientProvider);
  return api == null ? const UnavailableCallLogRepository() : RustCallLogRepository(api);
});

class UnavailableCallLogRepository implements CallLogRepository {
  const UnavailableCallLogRepository();

  @override
  Future<List<CallLogEntry>> calls(String businessId) =>
      throw StateError('Call log API is unavailable');
}

final callLogProvider = FutureProvider.autoDispose.family<List<CallLogEntry>, String>((
  ref,
  businessId,
) {
  return ref.watch(callLogRepositoryProvider).calls(businessId);
});

/// Reference clock for Today/Yesterday/weekday labels; overridable in tests
/// and goldens for deterministic date grouping.
final callLogNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);
