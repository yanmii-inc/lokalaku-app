// Publish state data layer (TASK-MOB-006, PRD §6.4). The sites row is the
// source of truth: version, build_status, published_at, url. Publish and
// unpublish go through the owner-only security-definer RPCs from migration
// 47 (enqueue_site_build lives in the TASK-MOB-005 repository).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';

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

class RustPublishRepository implements PublishRepository {
  RustPublishRepository(this._api);

  final RustApiClient _api;

  @override
  Future<SiteState?> load(String businessId) async {
    final response = await _api.get('/site', query: {'business_id': businessId});
    if (response.isEmpty) return null;
    return SiteState.fromRow(response);
  }

  @override
  Future<void> publish(String businessId) async {
    await _api.post('/site/publish', body: {'business_id': businessId});
  }

  @override
  Future<void> unpublish(String businessId) async {
    await _api.post('/site/unpublish', body: {'business_id': businessId});
  }
}

final publishRepositoryProvider = Provider<PublishRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoPublishRepository(demo.store);
  final rust = ref.watch(rustApiClientProvider);
  if (rust != null) return RustPublishRepository(rust);
  return const UnavailablePublishRepository();
});

final siteStateProvider = FutureProvider.autoDispose.family<SiteState?, String>((ref, businessId) {
  return ref.watch(publishRepositoryProvider).load(businessId);
});

typedef SiteUrlLauncher = Future<bool> Function(String url);

final siteUrlLauncherProvider = Provider<SiteUrlLauncher>((ref) {
  return (String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
});

class UnavailablePublishRepository implements PublishRepository {
  const UnavailablePublishRepository();

  @override
  Future<SiteState?> load(String businessId) => throw StateError('Publish API is unavailable');

  @override
  Future<void> publish(String businessId) => throw StateError('Publish API is unavailable');

  @override
  Future<void> unpublish(String businessId) => throw StateError('Publish API is unavailable');
}
