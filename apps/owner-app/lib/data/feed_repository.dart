// Feed repository + Riverpod providers (TASK-MOB-052).
// Production maps the `feed_posts` table shape; demo mode serves and mutates
// the Cedar St. Optical fixtures locally.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import 'feed_models.dart';

abstract class FeedRepository {
  Future<List<FeedPost>> posts(String businessId);

  Future<FeedPost> publish(String businessId, FeedPostDraft draft);
}

class SupabaseFeedRepository implements FeedRepository {
  SupabaseFeedRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<FeedPost>> posts(String businessId) async {
    final rows = await _client
        .from('feed_posts')
        .select('*')
        .eq('business_id', businessId)
        .order('created_at', ascending: false)
        .limit(50);
    return [for (final r in rows) FeedPost.fromDbRow(Map<String, dynamic>.from(r as Map))];
  }

  @override
  Future<FeedPost> publish(String businessId, FeedPostDraft draft) async {
    final inserted = await _client
        .from('feed_posts')
        .insert({
          'business_id': businessId,
          'author_name': draft.authorName,
          'author_handle': draft.authorHandle,
          'body': draft.body,
          'media_kind': draft.mediaKind.name,
          'video_duration_seconds': draft.videoDuration.inSeconds,
        })
        .select()
        .single();
    return FeedPost.fromDbRow(Map<String, dynamic>.from(inserted as Map));
  }
}

final feedRepositoryProvider = Provider<FeedRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoFeedRepository(demo.store);
  return SupabaseFeedRepository(Supabase.instance.client);
});

final feedPostsProvider = FutureProvider.autoDispose.family<List<FeedPost>, String>((
  ref,
  businessId,
) {
  return ref.watch(feedRepositoryProvider).posts(businessId);
});

/// Reference clock for relative timestamps (`12m`, `1h`, `1d`); overridable in
/// tests and goldens for deterministic rendering.
final feedNowProvider = Provider<DateTime Function()>((ref) => DateTime.now);
