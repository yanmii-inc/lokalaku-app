// Shared attachment renderer for owner-app chat bubbles (visitor photos,
// videos, voice notes, documents, and shared location pins).
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/chat_models.dart';
import '../design_system/design_system.dart';

String _formatBytes(int? bytes) {
  if (bytes == null || bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String _formatDuration(double? sec) {
  if (sec == null || !sec.isFinite || sec < 0) return '';
  final total = sec.floor();
  final mm = (total ~/ 60).toString().padLeft(2, '0');
  final ss = (total % 60).toString().padLeft(2, '0');
  return '$mm:$ss';
}

Uri? _safeHttpUri(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final uri = Uri.tryParse(raw);
  if (uri == null) return null;
  if (uri.scheme != 'https' && uri.scheme != 'http') return null;
  return uri;
}

Future<void> _openExternal(String? raw) async {
  final uri = _safeHttpUri(raw);
  if (uri == null) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Ignore launch failures on headless tests or unsupported devices.
  }
}

class ChatAttachmentList extends StatelessWidget {
  const ChatAttachmentList({
    super.key,
    required this.attachments,
    required this.foreground,
    required this.onDarkBubble,
  });

  final List<ChatAttachment> attachments;
  final Color foreground;
  final bool onDarkBubble;

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    final colors = context.counterlineColors;
    final cardBg = onDarkBubble
        ? Colors.white.withValues(alpha: 0.14)
        : colors.surfaceContainerLow;
    final borderColor = onDarkBubble
        ? Colors.white.withValues(alpha: 0.24)
        : colors.outlineVariant;
    final badgeBg = onDarkBubble ? Colors.white.withValues(alpha: 0.2) : colors.surfaceVariant;
    final badgeFg = onDarkBubble ? foreground : colors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < attachments.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs),
          _buildItem(attachments[i], cardBg, borderColor, badgeBg, badgeFg),
        ],
      ],
    );
  }

  Widget _buildItem(
    ChatAttachment att,
    Color cardBg,
    Color borderColor,
    Color badgeBg,
    Color badgeFg,
  ) {
    if (att.isLocation) {
      final lat = att.lat!;
      final lng = att.lng!;
      final mapUrl =
          'https://www.google.com/maps/search/?api=1&query=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
      final title = (att.label?.trim().isNotEmpty == true)
          ? att.label!.trim()
          : (att.address?.trim().isNotEmpty == true)
          ? att.address!.trim()
          : 'Lokasi dibagikan';
      return _tile(
        icon: Icons.location_on_outlined,
        title: title,
        subtitle: '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
        url: mapUrl,
        cardBg: cardBg,
        borderColor: borderColor,
        badgeBg: badgeBg,
        badgeFg: badgeFg,
      );
    }

    final url = att.url;
    if (att.kind == 'image' && _safeHttpUri(url) != null) {
      return InkWell(
        onTap: () => _openExternal(url),
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240, maxHeight: 220),
            child: Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _tile(
                icon: Icons.image_outlined,
                title: att.name ?? 'Foto',
                subtitle: _formatBytes(att.sizeBytes),
                url: url,
                cardBg: cardBg,
                borderColor: borderColor,
                badgeBg: badgeBg,
                badgeFg: badgeFg,
              ),
            ),
          ),
        ),
      );
    }

    if (att.kind == 'video') {
      return _tile(
        icon: Icons.videocam_outlined,
        title: att.name ?? 'Video',
        subtitle: _formatBytes(att.sizeBytes),
        url: url,
        cardBg: cardBg,
        borderColor: borderColor,
        badgeBg: badgeBg,
        badgeFg: badgeFg,
      );
    }

    if (att.kind == 'audio') {
      final dur = _formatDuration(att.durationSec);
      return _tile(
        icon: Icons.mic_none_rounded,
        title: dur.isEmpty ? 'Pesan suara' : 'Pesan suara · $dur',
        subtitle: _formatBytes(att.sizeBytes),
        url: url,
        cardBg: cardBg,
        borderColor: borderColor,
        badgeBg: badgeBg,
        badgeFg: badgeFg,
      );
    }

    return _tile(
      icon: Icons.insert_drive_file_outlined,
      title: att.name ?? 'Dokumen',
      subtitle: _formatBytes(att.sizeBytes),
      url: url,
      cardBg: cardBg,
      borderColor: borderColor,
      badgeBg: badgeBg,
      badgeFg: badgeFg,
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String? url,
    required Color cardBg,
    required Color borderColor,
    required Color badgeBg,
    required Color badgeFg,
  }) {
    final canOpen = _safeHttpUri(url) != null;
    return InkWell(
      onTap: canOpen ? () => _openExternal(url) : null,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Icon(icon, size: 18, color: badgeFg),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd.copyWith(color: foreground),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSm.copyWith(
                        color: foreground.withValues(alpha: 0.78),
                      ),
                    ),
                ],
              ),
            ),
            if (canOpen) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.open_in_new, size: 14, color: foreground.withValues(alpha: 0.75)),
            ],
          ],
        ),
      ),
    );
  }
}
