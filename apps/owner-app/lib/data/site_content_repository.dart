// Site content persistence + AI generation (TASK-MOB-005).
// generate-content runs as the caller (RLS applies); enqueue_site_build is a
// security-definer RPC that stamps sites + queues the worker job (TASK-MOB-006).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
import 'site_content_models.dart';

abstract class SiteContentRepository {
  /// Calls the generate-content edge function. [force] skips the profile-hash
  /// cache (per-section regenerate); the fresh result is still cached.
  Future<SiteContent> generate(String businessId, {bool force = false});

  Future<SiteContent?> load(String businessId);

  /// Persists content + enqueues a worker build. Returns the job id.
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent content);
}

class RustSiteContentRepository implements SiteContentRepository {
  RustSiteContentRepository(this._api);

  final RustApiClient _api;

  @override
  Future<SiteContent> generate(String businessId, {bool force = false}) async {
    final response = await _api.post(
      '/generate-content',
      body: {'business_id': businessId, 'force': force},
    );
    return SiteContent.fromJson(Map<String, dynamic>.from(response['content'] as Map));
  }

  @override
  Future<SiteContent?> load(String businessId) async {
    final response = await _api.get('/site', query: {'business_id': businessId});
    final content = response['content'];
    if (content is! Map) return null;
    return SiteContent.fromJson(Map<String, dynamic>.from(content));
  }

  @override
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent content) async {
    final response = await _api.post(
      '/site/publish',
      body: {'business_id': businessId, 'content': content.toJson()},
    );
    return (response['job_id'] as num?)?.toInt() ?? 0;
  }
}

final siteContentRepositoryProvider = Provider<SiteContentRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoSiteContentRepository(demo.store);
  final rust = ref.watch(rustApiClientProvider);
  if (rust != null) return RustSiteContentRepository(rust);
  return const UnavailableSiteContentRepository();
});

class UnavailableSiteContentRepository implements SiteContentRepository {
  const UnavailableSiteContentRepository();

  @override
  Future<SiteContent> generate(String businessId, {bool force = false}) =>
      throw StateError('Site content API is unavailable');

  @override
  Future<SiteContent?> load(String businessId) =>
      throw StateError('Site content API is unavailable');

  @override
  Future<int> saveAndEnqueueBuild(String businessId, SiteContent content) =>
      throw StateError('Site content API is unavailable');
}
