// Publish state data layer (TASK-MOB-006, PRD §6.4). The sites row is the
// source of truth: version, build_status, published_at, url. Publish and
// unpublish go through the owner-only security-definer RPCs from migration
// 47 (enqueue_site_build lives in the TASK-MOB-005 repository).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';

abstract class PublishRepository {
  /// The business's site row, or null when nothing was built yet.
  Future<SiteState?> load(String businessId);

  /// Publish (or republish) the current approved content.
  Future<void> publish(String businessId);

  /// Take the site down; content stays for republish (§6.4 AC4).
  Future<void> unpublish(String businessId);
}

class SiteState {
  const SiteState({required this.version, required this.buildStatus, this.publishedAt, this.url});

  factory SiteState.fromRow(Map<String, dynamic> row) => SiteState(
    version: (row['version'] ?? 0) as int,
    buildStatus: (row['build_status'] ?? 'queued') as String,
    publishedAt: row['published_at'] == null ? null : DateTime.parse(row['published_at'] as String),
    url: row['url'] as String?,
  );

  final int version;
  final String buildStatus; // queued | building | done | failed
  final DateTime? publishedAt;
  final String? url;

  bool get isPublished => publishedAt != null;
}

class SupabasePublishRepository implements PublishRepository {
  SupabasePublishRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<SiteState?> load(String businessId) async {
    final rows = await _client
        .from('sites')
        .select('version,build_status,published_at,url')
        .eq('business_id', businessId)
        .limit(1);
    if (rows.isEmpty) return null;
    return SiteState.fromRow(Map<String, dynamic>.from(rows.first as Map));
  }

  @override
  Future<void> publish(String businessId) =>
      _client.rpc('set_site_published', params: {'p_business_id': businessId, 'p_published': true});

  @override
  Future<void> unpublish(String businessId) => _client.rpc(
    'set_site_published',
    params: {'p_business_id': businessId, 'p_published': false},
  );
}

final publishRepositoryProvider = Provider<PublishRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoPublishRepository(demo.store);
  return SupabasePublishRepository(Supabase.instance.client);
});
