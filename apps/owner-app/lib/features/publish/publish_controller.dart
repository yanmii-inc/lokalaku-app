// Publish flow state (TASK-MOB-006, PRD §6.4). Polls the sites row while a
// build is queued/building; builds the live URL from the site's url column
// (worker) falling back to config site_base + slug.
import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config.dart';
import '../../data/publish_repository.dart';

/// Resolve the environment-aware site URL: worker-stamped `site.url` first,
/// else `endpoints.siteBase` + `slug`.
String? resolveSiteUrl(SiteState? site, String? slug, AppEndpoints? endpoints) {
  final u = site?.url;
  if (u != null && u.isNotEmpty) return u;
  final base = endpoints?.siteBase;
  if (base == null || slug == null || slug.isEmpty) return null;
  return base.endsWith('/') ? '$base$slug' : '$base/$slug';
}

class PublishState {
  const PublishState({this.site, this.working = false, this.errorCode});

  final SiteState? site;
  final bool working;

  /// `not_publishable` | `rpc_failed` | `load_failed`
  final String? errorCode;

  bool get hasSite => site != null;
  bool get isPublished => site?.isPublished ?? false;
  bool get isBuilding =>
      site != null && (site!.buildStatus == 'queued' || site!.buildStatus == 'building');
  bool get isFailed => site?.buildStatus == 'failed';

  /// Live URL: worker-stamped url first, else site_base/{slug}.
  String? liveUrl(String? slug, AppEndpoints endpoints) => resolveSiteUrl(site, slug, endpoints);

  PublishState copyWith({
    SiteState? site,
    bool? working,
    String? errorCode,
    bool clearError = false,
    bool clearSite = false,
  }) => PublishState(
    site: clearSite ? null : (site ?? this.site),
    working: working ?? this.working,
    errorCode: clearError ? null : (errorCode ?? this.errorCode),
  );
}

class PublishController extends AutoDisposeNotifier<PublishState> {
  Timer? _poll;

  @override
  PublishState build() {
    ref.onDispose(_stopPolling);
    return const PublishState();
  }

  void _stopPolling() {
    _poll?.cancel();
    _poll = null;
  }

  Future<void> load(String businessId, {String? slug}) async {
    state = state.copyWith(working: true, clearError: true);
    try {
      final repo = ref.read(publishRepositoryProvider);
      final site = await repo.load(businessId);
      state = state.copyWith(site: site, clearSite: site == null, working: false);
      if (site != null && _shouldPoll(site)) startPolling(businessId, slug: slug);
    } catch (_) {
      state = state.copyWith(working: false, errorCode: 'load_failed');
    }
  }

  bool _shouldPoll(SiteState s) => s.buildStatus == 'queued' || s.buildStatus == 'building';

  /// Poll the site row while a build is in flight (AC2 job status). Stops
  /// once the build reaches done/failed.
  void startPolling(String businessId, {String? slug}) {
    _stopPolling();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final site = await ref.read(publishRepositoryProvider).load(businessId);
        if (site == null) return;
        state = state.copyWith(site: site);
        if (!_shouldPoll(site)) _stopPolling();
      } on Exception {
        // Transient network errors: keep polling silently.
      }
    });
  }

  /// Publish: guarded by the generation review gate upstream (§6.4 AC2);
  /// the RPC re-checks ownership server-side.
  Future<void> publish(String businessId, {String? slug}) async {
    state = state.copyWith(working: true, clearError: true);
    try {
      await ref.read(publishRepositoryProvider).publish(businessId);
      final site = await ref.read(publishRepositoryProvider).load(businessId);
      state = state.copyWith(site: site, working: false);
      if (site != null && _shouldPoll(site)) startPolling(businessId, slug: slug);
    } on PlatformException {
      state = state.copyWith(working: false, errorCode: 'not_publishable');
    } catch (_) {
      state = state.copyWith(working: false, errorCode: 'rpc_failed');
    }
  }

  Future<void> unpublish(String businessId) async {
    state = state.copyWith(working: true, clearError: true);
    try {
      await ref.read(publishRepositoryProvider).unpublish(businessId);
      final site = await ref.read(publishRepositoryProvider).load(businessId);
      state = state.copyWith(site: site, working: false);
    } catch (_) {
      state = state.copyWith(working: false, errorCode: 'rpc_failed');
    }
  }
}

final publishProvider = AutoDisposeNotifierProvider<PublishController, PublishState>(
  PublishController.new,
);
