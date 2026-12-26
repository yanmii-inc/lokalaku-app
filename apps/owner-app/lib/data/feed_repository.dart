// Feed repository + Riverpod providers (TASK-MOB-052).
// Production maps the `feed_posts` table shape; demo mode serves and mutates
// the Cedar St. Optical fixtures locally.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
import 'feed_models.dart';

abstract class FeedRepository {
  Future<List<FeedPost>> posts(String businessId);

  Future<FeedPost> publish(String businessId, FeedPostDraft draft);

  Future<FeedPost> updatePost(String businessId, String postId, String body);

  Future<void> deletePost(String businessId, String postId);
}

class RustFeedRepository implements FeedRepository {
  RustFeedRepository(this._api);

  final RustApiClient _api;

  @override
  Future<List<FeedPost>> posts(String businessId) async {
    final response = await _api.get('/feed', query: {'business_id': businessId});
    final rows = response['posts'] as List<dynamic>? ?? const [];
    return rows.map((row) => FeedPost.fromDbRow(Map<String, dynamic>.from(row as Map))).toList();
  }

  @override
  Future<FeedPost> publish(String businessId, FeedPostDraft draft) async {
    final response = await _api.post(
      '/feed',
      body: {
        'business_id': businessId,
        'author_name': draft.authorName,
        'author_handle': draft.authorHandle,
        'body': draft.body,
        'media_kind': draft.mediaKind.name,
        'media_url': draft.mediaAsset,
      },
    );
    return FeedPost.fromDbRow(Map<String, dynamic>.from(response['post'] as Map));
  }

  @override
  Future<FeedPost> updatePost(String businessId, String postId, String body) async {
    final response = await _api.patch(
      '/feed/$postId',
      body: {'business_id': businessId, 'body': body},
    );
    return FeedPost.fromDbRow(Map<String, dynamic>.from(response['post'] as Map));
  }

  @override
  Future<void> deletePost(String businessId, String postId) async =>
      _api.delete('/feed/$postId', query: {'business_id': businessId});
}

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoFeedRepository(demo.store);
  final rust = ref.watch(rustApiClientProvider);
  if (rust != null) return RustFeedRepository(rust);
  return const UnavailableFeedRepository();
});

class UnavailableFeedRepository implements FeedRepository {
  const UnavailableFeedRepository();

  @override
  Future<List<FeedPost>> posts(String businessId) => throw StateError('Feed API is unavailable');

  @override
  Future<FeedPost> publish(String businessId, FeedPostDraft draft) =>
      throw StateError('Feed API is unavailable');

  @override
  Future<FeedPost> updatePost(String businessId, String postId, String body) =>
      throw StateError('Feed API is unavailable');

  @override
  Future<void> deletePost(String businessId, String postId) =>
      throw StateError('Feed API is unavailable');
}

final feedPostsProvider = FutureProvider.autoDispose.family<List<FeedPost>, String>((
  ref,
  businessId,
) {
  return ref.watch(feedRepositoryProvider).posts(businessId);
});

/// Reference clock for relative timestamps (`12m`, `1h`, `1d`); overridable in
/// tests and goldens for deterministic rendering.
final feedNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);
