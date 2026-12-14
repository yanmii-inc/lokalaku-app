// Site content persistence + AI generation (TASK-MOB-005).
// generate-content runs as the caller (RLS applies); enqueue_site_build is a
// security-definer RPC that stamps sites + queues the worker job (TASK-MOB-006).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import 'site_content_models.dart';

abstract class SiteContentRepository {
  /// Calls the generate-content edge function. [force] skips the profile-hash
  /// cache (per-section regenerate); the fresh result is still cached.
  Future<SiteContent> generate(String businessId, {bool force = false});

  Future<SiteContent?> load(String businessId);

  /// Persists content + enqueues a worker build. Returns the job id.
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent content);
}

class SupabaseSiteContentRepository implements SiteContentRepository {
  SupabaseSiteContentRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<SiteContent> generate(String businessId, {bool force = false}) async {
    try {
      final res = await _client.functions.invoke(
        'generate-content',
        headers: {'Content-Type': 'application/json'},
        body: {'business_id': businessId, 'force': force},
      );
      final raw = res.data;
      final data = Map<String, dynamic>.from(raw is Map ? raw : <String, dynamic>{});
      return SiteContent.fromJson(Map<String, dynamic>.from(data['content'] as Map));
    } on FunctionException catch (e) {
      final status = e.status;
      throw SiteGenException(status == 429 ? 'daily_cap_reached' : 'provider_error', status);
    } catch (_) {
      throw SiteGenException('network', 0);
    }
  }

  @override
  Future<SiteContent?> load(String businessId) async {
    final rows = await _client
        .from('sites')
        .select('content_json')
        .eq('business_id', businessId)
        .limit(1);
    if (rows.isEmpty) return null;
    return SiteContent.fromJson(
      Map<String, dynamic>.from(((rows.first as Map)['content_json'] ?? const {}) as Map),
    );
  }

  @override
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent content) async {
    final res = await _client.rpc(
      'enqueue_site_build',
      params: {'p_business_id': businessId, 'p_content': content.toJson()},
    );
    return (res as num).toInt();
  }
}

final siteContentRepositoryProvider = Provider<SiteContentRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoSiteContentRepository(demo.store);
  return SupabaseSiteContentRepository(Supabase.instance.client);
});
