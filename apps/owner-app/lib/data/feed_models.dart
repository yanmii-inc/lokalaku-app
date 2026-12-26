// Feed domain models for the Counterline Feeds screen (TASK-MOB-052).
// Rows map defensively from a future `feed_posts` table, and demo fixtures
// reuse the same immutable model shape.
import 'package:flutter/foundation.dart';

enum FeedMediaKind { none, photo, video }

DateTime? _ts(Object? v) => v == null ? null : DateTime.parse(v as String).toUtc();

int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? fallback;

@immutable
class FeedPostDraft {
  const FeedPostDraft({
    required this.authorName,
    required this.authorHandle,
    required this.createdAt,
    required this.body,
    this.mediaKind = FeedMediaKind.none,
    this.mediaAsset,
    this.videoDuration = Duration.zero,
  });

  final String authorName;
  final String authorHandle;
  final DateTime createdAt;
  final String body;
  final FeedMediaKind mediaKind;
  final String? mediaAsset;
  final Duration videoDuration;
}

@immutable
class FeedPost {
  const FeedPost({
    required this.id,
    required this.authorName,
    required this.authorHandle,
    required this.createdAt,
    required this.body,
    this.verified = true,
    this.flatAvatar = false,
    this.mediaKind = FeedMediaKind.none,
    this.mediaAsset,
    this.mediaUrl,
    this.videoDuration = Duration.zero,
    this.commentCount = 0,
    this.repostCount = 0,
    this.likeCount = 0,
    this.likedByMe = false,
  });

  final String id;
  final String authorName;
  final String authorHandle;
  final bool verified;
  final bool flatAvatar;
  final DateTime createdAt;
  final String body;
  final FeedMediaKind mediaKind;
  final String? mediaAsset;
  final String? mediaUrl;
  final Duration videoDuration;
  final int commentCount;
  final int repostCount;
  final int likeCount;
  final bool likedByMe;

  bool get hasMedia => mediaKind != FeedMediaKind.none;

  FeedPost copyWith({String? body, int? likeCount, bool? likedByMe}) => FeedPost(
    id: id,
    authorName: authorName,
    authorHandle: authorHandle,
    verified: verified,
    flatAvatar: flatAvatar,
    createdAt: createdAt,
    body: body ?? this.body,
    mediaKind: mediaKind,
    mediaAsset: mediaAsset,
    mediaUrl: mediaUrl,
    videoDuration: videoDuration,
    commentCount: commentCount,
    repostCount: repostCount,
    likeCount: likeCount ?? this.likeCount,
    likedByMe: likedByMe ?? this.likedByMe,
  );

  /// Maps a `feed_posts` row defensively into a [FeedPost].
  factory FeedPost.fromDbRow(Map<String, dynamic> row) {
    final mediaKindRaw = (row['media_kind'] as String?) ?? 'none';
    final mediaKind = switch (mediaKindRaw) {
      'photo' => FeedMediaKind.photo,
      'video' => FeedMediaKind.video,
      _ => FeedMediaKind.none,
    };
    final durationSeconds = _int(row['video_duration_seconds']);
    final authorRole = (row['author_role'] as String?) ?? 'shop';
    return FeedPost(
      id: row['id'] as String,
      authorName: ((row['author_name'] ?? '') as String).trim(),
      authorHandle: ((row['author_handle'] ?? '') as String).trim(),
      verified: row['verified'] as bool? ?? true,
      flatAvatar: authorRole == 'customer' || (row['flat_avatar'] as bool? ?? false),
      createdAt: _ts(row['created_at']) ?? DateTime.now().toUtc(),
      body: ((row['body'] ?? '') as String).trim(),
      mediaKind: mediaKind,
      mediaAsset: row['media_asset'] as String?,
      mediaUrl: row['media_url'] as String?,
      videoDuration: Duration(seconds: durationSeconds),
      commentCount: _int(row['comment_count']),
      repostCount: _int(row['repost_count']),
      likeCount: _int(row['like_count']),
      likedByMe: row['liked_by_me'] as bool? ?? false,
    );
  }
}
