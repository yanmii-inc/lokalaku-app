// Publish screen (TASK-MOB-006, PRD §6.4): WebView preview of the built
// site, publish/unpublish with build status, copy-link + the offline
// illustrated "add to Google Business Profile" guide (§6.4 AC3, §18.1 —
// copy-link is the permanent fallback, not a placeholder). The Google
// auto-update button slot (M004) is intentionally absent.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../config.dart';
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
  Widget build(BuildContext context) =>
      WebViewWidget(controller: _controller);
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
      ref
          .read(publishProvider.notifier)
          .load(widget.businessId, slug: widget.slug);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(publishProvider);
    final l10n = AppLocalizations.of(context)!;
    final endpoints =
        ref.watch(configProvider).valueOrNull?.endpoints ?? const AppEndpoints();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.publishTitle)),
      body: state.working && state.site == null
          ? const Center(child: CircularProgressIndicator())
          : state.errorCode == 'load_failed'
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(l10n.genErrorNetwork),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => ref
                            .read(publishProvider.notifier)
                            .load(widget.businessId, slug: widget.slug),
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                )
              : _Body(
                  businessId: widget.businessId,
                  slug: widget.slug,
                  endpoints: endpoints,
                ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.businessId,
    required this.slug,
    required this.endpoints,
  });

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
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.publishNotBuilt, textAlign: TextAlign.center),
        ),
      );
    }

    final url = state.liveUrl(slug, endpoints);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _StatusCard(
          state: state,
          l10n: l10n,
          url: url,
          onPublish: () => controller.publish(businessId, slug: slug),
          onUnpublish: () => controller.unpublish(businessId),
        ),
        if (url != null && state.isPublished) ...[
          const SizedBox(height: 12),
          _LinkCard(url: url, l10n: l10n),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              height: 420,
              child: buildPreviewWebView(url),
            ),
          ),
        ],
        const SizedBox(height: 12),
        _GuideCard(l10n: l10n),
        const SizedBox(height: 32),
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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    state.isPublished
                        ? l10n.publishStatusPublished
                        : l10n.publishStatusDraft,
                    style: Theme.of(context).textTheme.titleMedium,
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
              const SizedBox(height: 8),
              Text(l10n.publishBuilding),
            ],
            if (state.isFailed) ...[
              const SizedBox(height: 8),
              Text(l10n.publishBuildFailed,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('publish-confirm'),
                    onPressed: state.working ? null : onPublish,
                    icon: const Icon(Icons.public),
                    label: Text(
                      state.isPublished ? l10n.publishRepublish : l10n.publishCta,
                    ),
                  ),
                ),
                if (state.isPublished) ...[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    key: const Key('publish-unpublish'),
                    onPressed: state.working ? null : onUnpublish,
                    icon: const Icon(Icons.link_off),
                    label: Text(l10n.publishUnpublish),
                  ),
                ],
              ],
            ),
            if (state.errorCode == 'not_publishable') ...[
              const SizedBox(height: 8),
              Text(l10n.publishErrorNotPublishable,
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error)),
            ] else if (state.errorCode == 'rpc_failed') ...[
              const SizedBox(height: 8),
              Text(l10n.publishErrorRpc,
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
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
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: const Key('publish-link'),
        leading: const Icon(Icons.link),
        title: Text(url, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(l10n.publishLinkHint),
        trailing: IconButton(
          key: const Key('publish-copy'),
          tooltip: l10n.publishCopyButton,
          icon: const Icon(Icons.copy),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.publishCopied)),
              );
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
    return Card(
      margin: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: const Icon(Icons.help_outline),
          title: Text(l10n.publishGuideTitle),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _step(l10n.publishGuideStep1, Icons.my_location),
                  _step(l10n.publishGuideStep2, Icons.info_outline),
                  _step(l10n.publishGuideStep3, Icons.link),
                  _step(l10n.publishGuideStep4, Icons.copy),
                  _step(l10n.publishGuideStep5, Icons.verified_outlined),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(String text, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
