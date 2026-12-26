// Counterline Feed screen (TASK-MOB-052) matching Figma node 13-1049
// (`Feeds (Light Navbar · Mobile)`) with responsive centered desktop timeline.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/feed_models.dart';
import '../data/feed_repository.dart';
import '../data/profile_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';

enum FeedFilter { all, text, media }

/// Relative timestamp matching Figma (`12m`, `1h`, `3h`, `1d`).
String formatFeedRelativeTime(DateTime createdAt, {DateTime? now, AppLocalizations? l10n}) {
  final ref = (now ?? DateTime.now()).toUtc();
  final diff = ref.difference(createdAt.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) return l10n?.timeJustNow ?? '1m';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  return '${diff.inDays}d';
}

String formatFeedVideoDuration(Duration duration) {
  final mins = duration.inMinutes;
  final secs = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$mins:$secs';
}

String feedAuthorHandle(String name) {
  final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  return slug.isEmpty ? 'business' : slug;
}

List<FeedPost> filterFeedPosts(List<FeedPost> posts, FeedFilter filter) {
  return switch (filter) {
    FeedFilter.all => posts,
    FeedFilter.text => posts.where((p) => !p.hasMedia).toList(),
    FeedFilter.media => posts.where((p) => p.hasMedia).toList(),
  };
}

class FeedView extends ConsumerStatefulWidget {
  const FeedView({super.key, required this.businessId});

  final String businessId;

  @override
  ConsumerState<FeedView> createState() => _FeedViewState();
}

class _FeedViewState extends ConsumerState<FeedView> {
  final TextEditingController _composer = TextEditingController();
  final FocusNode _composerFocus = FocusNode();

  FeedFilter _filter = FeedFilter.all;
  FeedMediaKind _draftMedia = FeedMediaKind.none;
  bool _publishing = false;
  final Map<String, bool> _likedOverrides = <String, bool>{};

  @override
  void dispose() {
    _composer.dispose();
    _composerFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final l10n = AppLocalizations.of(context)!;
    final postsAsync = ref.watch(feedPostsProvider(widget.businessId));
    ref.watch(profileProvider(widget.businessId));
    final now = ref.watch(feedNowProvider)();

    final allPosts = postsAsync.valueOrNull ?? const <FeedPost>[];
    final filtered = filterFeedPosts(allPosts, _filter);

    final postChildren = <Widget>[
      for (int i = 0; i < filtered.length; i++) ...[
        _buildPostRow(colors, filtered[i], now),
        if (i < filtered.length - 1)
          Divider(height: 1, thickness: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
      ],
    ];

    return Container(
      color: colors.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(feedPostsProvider(widget.businessId));
            },
            child: CustomScrollView(
              key: const Key('feed-scroll-view'),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _buildTitleHeader(colors, l10n, allPosts.length)),
                PinnedHeaderSliver(child: _buildFilterBar(colors, l10n)),
                ...postsAsync.when(
                  loading: () => const [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                  error: (_, __) => [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildErrorState(colors, l10n),
                    ),
                  ],
                  data: (_) => [
                    SliverFloatingHeader(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildComposerCard(colors, l10n),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: colors.outlineVariant.withValues(alpha: 0.6),
                          ),
                        ],
                      ),
                    ),
                    if (allPosts.isEmpty)
                      SliverToBoxAdapter(child: _buildEmptyState(colors, l10n))
                    else if (filtered.isEmpty)
                      SliverToBoxAdapter(child: _buildNoMatchState(colors, l10n))
                    else
                      SliverList(delegate: SliverChildListDelegate(postChildren)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _publishPost(AppLocalizations l10n) async {
    final text = _composer.text.trim();
    if ((text.isEmpty && _draftMedia == FeedMediaKind.none) || _publishing) {
      return;
    }
    setState(() => _publishing = true);
    try {
      final now = ref.read(feedNowProvider)();
      final rawName = ref.read(profileProvider(widget.businessId)).valueOrNull?.name.trim() ?? '';
      final authorName = rawName.isEmpty ? l10n.unknownBusiness : rawName;
      final authorHandle = rawName.isEmpty
          ? 'business'
          : rawName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '').isEmpty
          ? 'business'
          : rawName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      await ref
          .read(feedRepositoryProvider)
          .publish(
            widget.businessId,
            FeedPostDraft(
              authorName: authorName,
              authorHandle: authorHandle,
              createdAt: now,
              body: text.isEmpty ? l10n.feedDefaultPostBody : text,
              mediaKind: _draftMedia,
              videoDuration: _draftMedia == FeedMediaKind.video
                  ? const Duration(seconds: 14)
                  : Duration.zero,
            ),
          );
      if (!mounted) return;
      _composer.clear();
      setState(() => _draftMedia = FeedMediaKind.none);
      ref.invalidate(feedPostsProvider(widget.businessId));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.feedPublishError)));
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _editPost(FeedPost post, AppLocalizations l10n) async {
    final controller = TextEditingController(text: post.body);
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        key: Key('feed-edit-dialog-${post.id}'),
        title: Text(l10n.feedEditTitle),
        content: TextField(
          key: const Key('feed-edit-input'),
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
          maxLength: 500,
          decoration: InputDecoration(hintText: l10n.feedEditHint),
        ),
        actions: [
          TextButton(
            key: const Key('feed-edit-cancel'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('feed-edit-save'),
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(l10n.feedEditSave),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null || saved.isEmpty || saved == post.body || !mounted) {
      return;
    }
    try {
      await ref.read(feedRepositoryProvider).updatePost(widget.businessId, post.id, saved);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.feedEditError)));
      }
      return;
    }
    if (!mounted) return;
    ref.invalidate(feedPostsProvider(widget.businessId));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.feedEdited)));
  }

  Future<void> _confirmDeletePost(FeedPost post, AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: Key('feed-delete-dialog-${post.id}'),
        title: Text(l10n.feedDelete),
        content: Text(l10n.feedDeleteConfirm),
        actions: [
          TextButton(
            key: const Key('feed-delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('feed-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.feedDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(feedRepositoryProvider).deletePost(widget.businessId, post.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.feedDeleteError)));
      }
      return;
    }
    if (!mounted) return;
    ref.invalidate(feedPostsProvider(widget.businessId));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.feedDeleted)));
  }

  Widget _buildTitleHeader(CounterlineColorTokens colors, AppLocalizations l10n, int postCount) {
    return AppViewHeader(
      title: l10n.feedTitle,
      count: postCount,
      countKey: const Key('feed-count-badge'),
      subtitle: l10n.feedSubtitle,
      showBottomBorder: false,
    );
  }

  Widget _buildFilterBar(CounterlineColorTokens colors, AppLocalizations l10n) {
    return Container(
      key: const Key('feed-filter-bar'),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6))),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FeedFilterPill(
              key: const Key('feed-filter-all'),
              label: l10n.feedFilterAll,
              selected: _filter == FeedFilter.all,
              colors: colors,
              onTap: () => setState(() => _filter = FeedFilter.all),
            ),
            const SizedBox(width: AppSpacing.xs),
            _FeedFilterPill(
              key: const Key('feed-filter-text'),
              label: l10n.feedFilterText,
              selected: _filter == FeedFilter.text,
              colors: colors,
              onTap: () => setState(() => _filter = FeedFilter.text),
            ),
            const SizedBox(width: AppSpacing.xs),
            _FeedFilterPill(
              key: const Key('feed-filter-media'),
              label: l10n.feedFilterMedia,
              selected: _filter == FeedFilter.media,
              colors: colors,
              onTap: () => setState(() => _filter = FeedFilter.media),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposerCard(CounterlineColorTokens colors, AppLocalizations l10n) {
    return Container(
      key: const Key('feed-composer-card'),
      color: colors.surfaceContainerLowest,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ShopEmblemAvatar(colors: colors, verified: false, size: 40),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  key: const Key('feed-composer-input'),
                  controller: _composer,
                  focusNode: _composerFocus,
                  maxLines: 3,
                  minLines: 1,
                  style: AppTypography.bodyMd.copyWith(color: colors.onSurface),
                  decoration: InputDecoration(
                    hintText: l10n.feedComposerHint,
                    hintStyle: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ],
          ),
          if (_draftMedia != FeedMediaKind.none) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              key: const Key('feed-draft-attachment'),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppRadii.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CounterlineIcon(
                    _draftMedia == FeedMediaKind.photo
                        ? CounterlineIcons.photo
                        : CounterlineIcons.video,
                    size: 14,
                    color: colors.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      _draftMedia == FeedMediaKind.photo
                          ? l10n.feedAttachedPhotoLabel
                          : l10n.feedAttachedVideoLabel,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(color: colors.primary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  InkWell(
                    onTap: () => setState(() => _draftMedia = FeedMediaKind.none),
                    child: CounterlineIcon(CounterlineIcons.close, size: 14, color: colors.primary),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, thickness: 1, color: colors.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _ComposerIconButton(
                key: const Key('feed-attach-photo'),
                icon: CounterlineIcons.photo,
                selected: _draftMedia == FeedMediaKind.photo,
                tooltip: l10n.feedAttachPhoto,
                colors: colors,
                onTap: () => setState(() {
                  _draftMedia = _draftMedia == FeedMediaKind.photo
                      ? FeedMediaKind.none
                      : FeedMediaKind.photo;
                }),
              ),
              const SizedBox(width: AppSpacing.xs),
              _ComposerIconButton(
                key: const Key('feed-attach-video'),
                icon: CounterlineIcons.video,
                selected: _draftMedia == FeedMediaKind.video,
                tooltip: l10n.feedAttachVideo,
                colors: colors,
                onTap: () => setState(() {
                  _draftMedia = _draftMedia == FeedMediaKind.video
                      ? FeedMediaKind.none
                      : FeedMediaKind.video;
                }),
              ),
              const Spacer(),
              FilledButton(
                key: const Key('feed-publish-btn'),
                onPressed: _publishing ? null : () => _publishPost(l10n),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  minimumSize: const Size(48, 48),
                  textStyle: AppTypography.labelMd,
                ),
                child: Text(l10n.feedPublish),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPostRow(CounterlineColorTokens colors, FeedPost post, DateTime now) {
    final l10n = AppLocalizations.of(context)!;
    final liked = _likedOverrides[post.id] ?? post.likedByMe;
    final likeDelta = (liked ? 1 : 0) - (post.likedByMe ? 1 : 0);
    final displayLikes = (post.likeCount + likeDelta).clamp(0, 1 << 30);

    return Container(
      key: Key('feed-post-${post.id}'),
      color: colors.surface,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.flatAvatar)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Container(
                key: Key('feed-flat-avatar-${post.id}'),
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: colors.verified, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: CounterlineIcon(CounterlineIcons.check, size: 13, color: colors.onVerified),
              ),
            )
          else
            _ShopEmblemAvatar(colors: colors, verified: post.verified, size: 36),
          SizedBox(width: post.flatAvatar ? AppSpacing.md : AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.titleMd.copyWith(color: colors.onSurface),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              '@${post.authorHandle}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      formatFeedRelativeTime(post.createdAt, now: now, l10n: l10n),
                      style: AppTypography.monoMd.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(post.body, style: AppTypography.bodyMd.copyWith(color: colors.onSurface)),
                if (post.hasMedia) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _buildMediaPreview(colors, post),
                ],
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    _EngagementMetric(
                      icon: CounterlineIcons.chat,
                      count: post.commentCount,
                      colors: colors,
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    _EngagementMetric(
                      icon: CounterlineIcons.repost,
                      count: post.repostCount,
                      colors: colors,
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    InkWell(
                      key: Key('feed-like-${post.id}'),
                      borderRadius: BorderRadius.circular(AppRadii.full),
                      onTap: () => setState(() => _likedOverrides[post.id] = !liked),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 40),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: _EngagementMetric(
                            icon: CounterlineIcons.heart,
                            count: displayLikes,
                            active: liked,
                            colors: colors,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _PostActionButton(
                      key: Key('feed-edit-${post.id}'),
                      icon: Icons.edit_outlined,
                      tooltip: l10n.feedEdit,
                      color: colors.onSurfaceVariant,
                      onTap: () => _editPost(post, l10n),
                    ),
                    _PostActionButton(
                      key: Key('feed-delete-${post.id}'),
                      icon: Icons.delete_outline,
                      tooltip: l10n.feedDelete,
                      color: colors.onSurfaceVariant,
                      onTap: () => _confirmDeletePost(post, l10n),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaPreview(CounterlineColorTokens colors, FeedPost post) {
    final Widget imageWidget;
    if (post.mediaAsset != null && post.mediaAsset!.isNotEmpty) {
      imageWidget = Image.asset(
        post.mediaAsset!,
        width: double.infinity,
        height: 152,
        fit: BoxFit.cover,
      );
    } else if (post.mediaUrl != null && post.mediaUrl!.isNotEmpty) {
      imageWidget = Image.network(
        post.mediaUrl!,
        width: double.infinity,
        height: 152,
        fit: BoxFit.cover,
      );
    } else {
      imageWidget = Container(
        height: 152,
        color: colors.surfaceContainerLow,
        alignment: Alignment.center,
        child: CounterlineIcon(
          post.mediaKind == FeedMediaKind.video ? CounterlineIcons.video : CounterlineIcons.photo,
          size: 32,
          color: colors.onSurfaceVariant,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.xl),
      child: Stack(
        alignment: Alignment.center,
        children: [
          imageWidget,
          if (post.mediaKind == FeedMediaKind.video) ...[
            Positioned.fill(child: ColoredBox(color: colors.inverseSurface.withValues(alpha: 0.2))),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest.withValues(alpha: 0.92),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.onSurface.withValues(alpha: 0.16),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: CounterlineIcon(CounterlineIcons.play, size: 20, color: colors.primary),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.inverseSurface.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(AppRadii.full),
                ),
                child: Text(
                  formatFeedVideoDuration(
                    post.videoDuration == Duration.zero
                        ? const Duration(seconds: 14)
                        : post.videoDuration,
                  ),
                  style: AppTypography.monoMd.copyWith(color: colors.inverseOnSurface),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(CounterlineColorTokens colors, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: AppEmptyState(
        counterlineIcon: CounterlineIcons.feed,
        title: l10n.feedEmptyTitle,
        message: l10n.feedEmptyBody,
      ),
    );
  }

  Widget _buildNoMatchState(CounterlineColorTokens colors, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: AppEmptyState(
        counterlineIcon: CounterlineIcons.feed,
        title: l10n.feedNoMatchTitle,
        message: l10n.feedNoMatchBody,
      ),
    );
  }

  Widget _buildErrorState(CounterlineColorTokens colors, AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: AppEmptyState(
          counterlineIcon: CounterlineIcons.feed,
          title: l10n.error,
          message: l10n.feedLoadErrorBody,
          action: AppPrimaryButton(
            label: l10n.retry,
            expand: false,
            onPressed: () => ref.invalidate(feedPostsProvider(widget.businessId)),
          ),
        ),
      ),
    );
  }
}

class _ShopEmblemAvatar extends StatelessWidget {
  const _ShopEmblemAvatar({required this.colors, required this.verified, required this.size});

  final CounterlineColorTokens colors;
  final bool verified;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 2,
      height: size + 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: colors.surfaceVariant,
              shape: BoxShape.circle,
              border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
            ),
            alignment: Alignment.center,
            child: CounterlineIcon(CounterlineIcons.eyeglasses, size: 20, color: colors.primary),
          ),
          if (verified)
            Positioned(
              bottom: -1,
              right: -1,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: colors.verified,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 2),
                ),
                alignment: Alignment.center,
                child: CounterlineIcon(CounterlineIcons.check, size: 9, color: colors.onVerified),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeedFilterPill extends StatelessWidget {
  const _FeedFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AnimatedContainer(
              duration: AppMotion.stateChange,
              curve: AppMotion.stateCurve,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: selected ? colors.primary : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadii.full),
                border: selected
                    ? null
                    : Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Text(
                label,
                style: AppTypography.labelMd.copyWith(
                  color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ComposerIconButton extends StatelessWidget {
  const _ComposerIconButton({
    super.key,
    required this.icon,
    required this.selected,
    required this.tooltip,
    required this.colors,
    required this.onTap,
  });

  final CounterlineIconName icon;
  final bool selected;
  final String tooltip;
  final CounterlineColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.full),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? colors.primary : colors.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: CounterlineIcon(
                  icon,
                  size: 16,
                  color: selected ? colors.onPrimary : colors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PostActionButton extends StatelessWidget {
  const _PostActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 18, color: color)),
      ),
    );
  }
}

class _EngagementMetric extends StatelessWidget {
  const _EngagementMetric({
    required this.icon,
    required this.count,
    required this.colors,
    this.active = false,
  });

  final CounterlineIconName icon;
  final int count;
  final CounterlineColorTokens colors;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final fg = active ? colors.secondary : colors.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CounterlineIcon(icon, size: 16, color: fg),
        const SizedBox(width: 6),
        Text('$count', style: AppTypography.monoSm.copyWith(color: fg)),
      ],
    );
  }
}
