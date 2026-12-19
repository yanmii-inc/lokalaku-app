// Publish screen (TASK-MOB-006, PRD §6.4): WebView preview of the built
// site, publish/unpublish with build status, copy-link + the offline
// illustrated "add to Google Business Profile" guide (§6.4 AC3, §18.1 —
// copy-link is the permanent fallback, not a placeholder). The Google
// auto-update button slot (M004) is intentionally absent.
//
// TASK-MOB-049: Counterline tonal cards, Fraunces status heading, pill
// actions and custom icons. Publish state and keys stay unchanged.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../config.dart';
import '../../demo/demo_mode.dart';
import '../../demo/demo_site_preview.dart';
import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/config_provider.dart';
import 'publish_controller.dart';

/// Platform shim so widget tests never construct a real WebView (the
/// dart:io WebView widget has no test platform implementation).
PublishPreviewWebView buildPreviewWebView(String url) =>
    const _DefaultPreviewWebViewBuilder().build(url);

abstract class PublishPreviewWebView extends StatefulWidget {
  const PublishPreviewWebView(this.url, {super.key});

  final String url;
}

class _DefaultPreviewWebViewBuilder {
  const _DefaultPreviewWebViewBuilder();

  PublishPreviewWebView build(String url) => _WebViewPreview(url: url);
}

class _WebViewPreview extends StatefulWidget implements PublishPreviewWebView {
  const _WebViewPreview({required this.url});

  @override
  final String url;

  @override
  State<_WebViewPreview> createState() => _WebViewPreviewState();
}

class _WebViewPreviewState extends State<_WebViewPreview> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  void didUpdateWidget(covariant _WebViewPreview old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}

class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key, required this.businessId, this.slug});

  final String businessId;
  final String? slug;

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(publishProvider.notifier).load(widget.businessId, slug: widget.slug);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(publishProvider);
    final l10n = AppLocalizations.of(context)!;
    final endpoints = ref.watch(configProvider).valueOrNull?.endpoints ?? const AppEndpoints();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.publishTitle)),
      body: state.working && state.site == null
          ? const Center(child: CircularProgressIndicator())
          : state.errorCode == 'load_failed'
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: AppEmptyState(
                  key: const Key('publish-error'),
                  counterlineIcon: CounterlineIcons.publish,
                  title: l10n.genErrorNetwork,
                  action: AppSecondaryButton(
                    key: const Key('publish-retry'),
                    label: l10n.retry,
                    onPressed: () => ref
                        .read(publishProvider.notifier)
                        .load(widget.businessId, slug: widget.slug),
                  ),
                ),
              ),
            )
          : _Body(businessId: widget.businessId, slug: widget.slug, endpoints: endpoints),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.businessId, required this.slug, required this.endpoints});

  final String businessId;
  final String? slug;
  final AppEndpoints endpoints;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(publishProvider);
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(publishProvider.notifier);

    if (!state.hasSite) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppEmptyState(
            key: const Key('publish-empty'),
            counterlineIcon: CounterlineIcons.publish,
            title: l10n.publishNotBuilt,
          ),
        ),
      );
    }

    final url = state.liveUrl(slug, endpoints);
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _StatusCard(
          state: state,
          l10n: l10n,
          url: url,
          onPublish: () => controller.publish(businessId, slug: slug),
          onUnpublish: () => controller.unpublish(businessId),
        ),
        if (url != null && state.isPublished) ...[
          const SizedBox(height: AppSpacing.md),
          _LinkCard(url: url, l10n: l10n),
          const SizedBox(height: AppSpacing.md),
          // Demo mode renders the page from fixtures; production keeps the
          // WebView of the real published URL.
          if (ref.watch(demoSessionProvider) != null)
            DemoPreviewCard(businessId: businessId)
          else
            Container(
              key: const Key('publish-preview'),
              height: 420,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadii.xxl),
                border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.65)),
              ),
              child: buildPreviewWebView(url),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        _GuideCard(l10n: l10n),
        const SizedBox(height: AppSpacing.section),
      ],
    );
  }
}

class _StatusCard extends ConsumerWidget {
  const _StatusCard({
    required this.state,
    required this.l10n,
    required this.url,
    required this.onPublish,
    required this.onUnpublish,
  });

  final PublishState state;
  final AppLocalizations l10n;
  final String? url;
  final VoidCallback onPublish;
  final VoidCallback onUnpublish;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final building = state.isBuilding;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return AppSurface(
      key: const Key('publish-status-card'),
      radius: AppRadii.xxl,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: state.isPublished ? scheme.primaryContainer : colors.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: CounterlineIcon(
                  state.isPublished ? CounterlineIcons.checkCircle : CounterlineIcons.publish,
                  size: 20,
                  color: state.isPublished ? scheme.onPrimaryContainer : colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  state.isPublished ? l10n.publishStatusPublished : l10n.publishStatusDraft,
                  style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
                ),
              ),
              if (building)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          if (building) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.publishBuilding,
              style: AppTypography.bodyMd.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
          if (state.isFailed) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.publishBuildFailed,
              style: AppTypography.bodyMd.copyWith(color: scheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppPrimaryButton(
                  key: const Key('publish-confirm'),
                  icon: Icons.public,
                  label: state.isPublished ? l10n.publishRepublish : l10n.publishCta,
                  onPressed: state.working ? null : onPublish,
                ),
              ),
              if (state.isPublished) ...[
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppSecondaryButton(
                    key: const Key('publish-unpublish'),
                    icon: Icons.link_off,
                    label: l10n.publishUnpublish,
                    expand: true,
                    onPressed: state.working ? null : onUnpublish,
                  ),
                ),
              ],
            ],
          ),
          if (state.errorCode == 'not_publishable') ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.publishErrorNotPublishable,
              style: AppTypography.bodyMd.copyWith(color: scheme.error),
            ),
          ] else if (state.errorCode == 'rpc_failed') ...[
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.publishErrorRpc, style: AppTypography.bodyMd.copyWith(color: scheme.error)),
          ],
        ],
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.url, required this.l10n});

  final String url;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return AppSurface(
      radius: AppRadii.xxl,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: ListTile(
        key: const Key('publish-link'),
        contentPadding: EdgeInsets.zero,
        leading: CounterlineIcon(CounterlineIcons.publish, size: 20, color: scheme.primary),
        title: Text(
          url,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.monoSm.copyWith(color: colors.onSurface),
        ),
        subtitle: Text(
          l10n.publishLinkHint,
          style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
        ),
        trailing: IconButton(
          key: const Key('publish-copy'),
          tooltip: l10n.publishCopyButton,
          icon: Icon(Icons.copy, color: colors.onSurfaceVariant),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.publishCopied)));
            }
          },
        ),
      ),
    );
  }
}

/// Illustrated (text-step) offline guide for adding the link to Google
/// Business Profile — bundled strings, no network (§6.4 AC3, §18.1).
class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return AppSurface(
      key: const Key('publish-guide'),
      radius: AppRadii.xxl,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          leading: CounterlineIcon(CounterlineIcons.shield, size: 20, color: scheme.primary),
          title: Text(
            l10n.publishGuideTitle,
            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _step(context, l10n.publishGuideStep1, CounterlineIcons.store),
                  _step(context, l10n.publishGuideStep2, CounterlineIcons.shield),
                  _step(context, l10n.publishGuideStep3, CounterlineIcons.publish),
                  _step(context, l10n.publishGuideStep4, CounterlineIcons.customers),
                  _step(context, l10n.publishGuideStep5, CounterlineIcons.checkCircle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(BuildContext context, String text, CounterlineIconName icon) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CounterlineIcon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodyMd.copyWith(color: context.counterlineColors.onSurface),
          ),
        ),
      ],
    ),
  );
}
