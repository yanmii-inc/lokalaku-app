// Focused single-asset brand image flows (TASK-MOB-062):
// - BrandLogoScreen uploads the one exclusive business logo (`is_logo`).
// - BrandHeroScreen selects/sets an exclusive gallery hero or uploads a new
//   gallery photo and marks/lets it be chosen without opening PhotosScreen.
// Both reuse the existing picker, compressor, repository and photosProvider;
// the full multi-photo gallery manager stays in PhotosScreen.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/photo_models.dart';
import '../data/photo_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';

enum _BrandUploadState { compressing, uploading, failed }

class _BrandUploadSlot {
  _BrandUploadSlot(this.id, this.path);

  final int id;
  final String path;
  Uint8List bytes = Uint8List(0);
  PhotoUploadTicket? ticket;
  _BrandUploadState state = _BrandUploadState.compressing;
}

/// Pick → compress → begin ticket → PUT original → refresh provider.
/// Failed slots keep retry/cancel actions and retries always re-begin with a
/// fresh signed URL; empty bytes are rejected instead of uploaded.
class BrandImageUploadSection extends ConsumerStatefulWidget {
  const BrandImageUploadSection({
    super.key,
    required this.businessId,
    required this.isLogo,
    required this.keyPrefix,
    this.markAsHero = false,
    this.onUploaded,
  });

  final String businessId;
  final bool isLogo;

  /// When true, the uploaded gallery row is also set as the exclusive hero.
  final bool markAsHero;

  /// Prefixes keys: `<prefix>-pick-camera`, `<prefix>-pick-gallery`,
  /// `<prefix>-upload-state-*`, `<prefix>-upload-retry-*`, etc.
  final String keyPrefix;
  final VoidCallback? onUploaded;

  @override
  ConsumerState<BrandImageUploadSection> createState() => _BrandImageUploadSectionState();
}

class _BrandImageUploadSectionState extends ConsumerState<BrandImageUploadSection> {
  final List<_BrandUploadSlot> _slots = [];
  int _nextSlotId = 1;

  PhotoRepository get _repo => ref.read(photoRepositoryProvider);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppPillButton(
                key: Key('${widget.keyPrefix}-pick-camera'),
                label: l10n.photosAddCamera,
                icon: Icons.photo_camera_outlined,
                expand: true,
                onPressed: () => _pick(fromCamera: true),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppPillButton(
                key: Key('${widget.keyPrefix}-pick-gallery'),
                label: l10n.photosAddGallery,
                icon: Icons.photo_outlined,
                expand: true,
                onPressed: () => _pick(fromCamera: false),
              ),
            ),
          ],
        ),
        for (var i = 0; i < _slots.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: _slotTile(i, _slots[i], l10n),
          ),
      ],
    );
  }

  Widget _slotTile(int i, _BrandUploadSlot slot, AppLocalizations l10n) {
    final keyPart = slot.ticket?.photoId ?? 'slot-${slot.id}';
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final failed = slot.state == _BrandUploadState.failed;
    return AppSurface(
      key: Key('${widget.keyPrefix}-slot-${slot.id}'),
      radius: AppRadii.xxl,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: SizedBox(
          width: 56,
          height: 56,
          child: Center(
            child: failed
                ? CounterlineIcon(CounterlineIcons.shield, size: 24, color: scheme.error)
                : const CircularProgressIndicator(),
          ),
        ),
        title: Text(
          failed ? l10n.uploadFailed : l10n.photoUploading,
          key: Key('${widget.keyPrefix}-upload-state-$keyPart'),
          style: AppTypography.labelLg.copyWith(color: failed ? scheme.error : colors.onSurface),
        ),
        trailing: failed
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: Key('${widget.keyPrefix}-upload-retry-$i'),
                    tooltip: l10n.uploadRetry,
                    onPressed: () => _retry(slot),
                    icon: Icon(Icons.refresh, color: scheme.primary),
                  ),
                  IconButton(
                    key: Key('${widget.keyPrefix}-upload-cancel-$i'),
                    tooltip: l10n.uploadCancel,
                    onPressed: () => _cancel(slot),
                    icon: Icon(Icons.close, color: colors.onSurfaceVariant),
                  ),
                ],
              )
            : null,
      ),
    );
  }

  Future<void> _pick({required bool fromCamera}) async {
    final picker = ref.read(photoPickerProvider);
    final path = await (fromCamera ? picker.pickFromCamera() : picker.pickFromGallery());
    if (path == null || !mounted) return;
    final slot = _BrandUploadSlot(_nextSlotId++, path);
    setState(() => _slots.add(slot));
    await _compressAndUpload(slot);
  }

  Future<void> _compressAndUpload(_BrandUploadSlot slot) async {
    if (!mounted) return;
    setState(() => slot.state = _BrandUploadState.compressing);
    try {
      slot.bytes = await ref.read(photoCompressorProvider).compress(slot.path);
    } catch (error) {
      debugPrint('Brand image compress failed: $error');
      if (!mounted) return;
      setState(() => slot.state = _BrandUploadState.failed);
      return;
    }
    if (!mounted) return;
    await _beginAndPut(slot);
  }

  Future<void> _beginAndPut(_BrandUploadSlot slot) async {
    if (slot.bytes.isEmpty) {
      if (mounted) {
        setState(() => slot.state = _BrandUploadState.failed);
      }
      return;
    }
    if (!mounted) return;
    setState(() => slot.state = _BrandUploadState.uploading);
    try {
      slot.ticket = await _repo.beginUpload(businessId: widget.businessId, isLogo: widget.isLogo);
      await _repo.putOriginal(slot.ticket!, slot.bytes);
      if (widget.markAsHero) {
        await _repo.setHero(widget.businessId, slot.ticket!.photoId);
      }
    } on PhotoCapReached {
      if (!mounted) return;
      _dropSlot(slot);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.photosCap)));
      return;
    } catch (error) {
      debugPrint('Brand image upload failed: $error');
      if (!mounted) return;
      setState(() => slot.state = _BrandUploadState.failed);
      return;
    }
    if (!mounted) return;
    _dropSlot(slot);
    ref.invalidate(photosProvider(widget.businessId));
    widget.onUploaded?.call();
  }

  Future<void> _retry(_BrandUploadSlot slot) async {
    final stale = slot.ticket;
    if (stale != null) {
      try {
        await _repo.cancelUpload(stale);
      } catch (_) {
        // Row cleanup is best-effort; retry still starts from a fresh ticket.
      }
      slot.ticket = null;
    }
    if (!mounted) return;
    if (slot.bytes.isEmpty) {
      // Compression failed before any row existed; retry from the source.
      await _compressAndUpload(slot);
      return;
    }
    await _beginAndPut(slot);
  }

  Future<void> _cancel(_BrandUploadSlot slot) async {
    final ticket = slot.ticket;
    if (ticket != null) {
      try {
        await _repo.cancelUpload(ticket);
      } catch (_) {
        // Keep the slot removable even if row cleanup fails.
      }
    }
    if (!mounted) return;
    _dropSlot(slot);
  }

  void _dropSlot(_BrandUploadSlot slot) {
    if (!mounted) return;
    setState(() => _slots.remove(slot));
  }
}

/// Dedicated one-image logo flow reached from the Shop Presence brand card.
class BrandLogoScreen extends StatelessWidget {
  const BrandLogoScreen({super.key, required this.businessId});

  final String businessId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      key: const Key('brand-logo-screen'),
      appBar: AppBar(title: Text(l10n.shopChangeLogo)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AppSurface(
            tone: AppSurfaceTone.quiet,
            radius: AppRadii.xxl,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLowest,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: CounterlineIcon(
                    CounterlineIcons.eyeglasses,
                    size: 26,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.brandLogoBody,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          BrandImageUploadSection(
            businessId: businessId,
            isLogo: true,
            keyPrefix: 'logo',
            onUploaded: () {
              if (context.mounted) Navigator.of(context).pop(true);
            },
          ),
        ],
      ),
    );
  }
}

/// Dedicated hero update flow: select an existing gallery photo as the
/// exclusive hero or upload a new gallery photo from camera/gallery.
class BrandHeroScreen extends ConsumerWidget {
  const BrandHeroScreen({super.key, required this.businessId});

  final String businessId;

  Future<void> _choose(BuildContext context, WidgetRef ref, Photo photo) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(photoRepositoryProvider).setHero(businessId, photo.id);
    } catch (error) {
      debugPrint('Setting hero photo failed: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.shopPresenceSaveError)));
      return;
    }
    ref.invalidate(photosProvider(businessId));
    if (context.mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Photo photo) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.photoDelete),
        content: Text(l10n.photoDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('hero-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.photoDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(photoRepositoryProvider).delete(businessId, photo.id);
    } catch (error) {
      debugPrint('Deleting hero photo failed: $error');
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.shopPresenceSaveError)));
      return;
    }
    ref.invalidate(photosProvider(businessId));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.photoDeleted)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final async = ref.watch(photosProvider(businessId));
    final photos = (async.valueOrNull ?? const <Photo>[]).where((photo) => !photo.isLogo).toList();
    final assetBase = ref.watch(assetBaseUrlProvider);

    return Scaffold(
      key: const Key('brand-hero-screen'),
      appBar: AppBar(title: Text(l10n.shopChangeHero)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          AppSurface(
            tone: AppSurfaceTone.quiet,
            radius: AppRadii.xxl,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CounterlineIcon(CounterlineIcons.photo, size: 24, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.brandHeroBody,
                    style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          BrandImageUploadSection(
            businessId: businessId,
            isLogo: false,
            keyPrefix: 'hero',
            markAsHero: true,
            onUploaded: () {
              if (context.mounted) Navigator.of(context).pop(true);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.brandHeroChooseExisting,
            style: AppTypography.titleMd.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (async.isLoading && photos.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (async.hasError && photos.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l10n.brandHeroLoadError,
                key: const Key('hero-load-error'),
                style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
              ),
            )
          else if (photos.isEmpty)
            AppEmptyState(
              key: const Key('hero-empty'),
              counterlineIcon: CounterlineIcons.photo,
              title: l10n.brandHeroEmpty,
            )
          else
            for (var i = 0; i < photos.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _heroOption(context, ref, photos[i], i, assetBase, l10n),
              ),
        ],
      ),
    );
  }

  Widget _heroOption(
    BuildContext context,
    WidgetRef ref,
    Photo photo,
    int index,
    String assetBase,
    AppLocalizations l10n,
  ) {
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final url = photo.publicUrl(assetBase);
    return AppSurface(
      radius: AppRadii.xxl,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: ListTile(
        key: Key('hero-option-${photo.id}'),
        contentPadding: EdgeInsets.zero,
        onTap: () => _choose(context, ref, photo),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: SizedBox(
            width: 56,
            height: 56,
            child: photo.isProcessed && url != null
                ? Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Icon(Icons.broken_image_outlined, color: colors.onSurfaceVariant),
                  )
                : Center(
                    child: CounterlineIcon(
                      CounterlineIcons.waitingLine,
                      size: 24,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
          ),
        ),
        title: Text(
          photo.altText ?? '#${index + 1}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelLg.copyWith(color: colors.onSurface),
        ),
        subtitle: Text(
          photo.isHero
              ? l10n.brandHeroCurrent
              : (photo.isProcessed ? l10n.photoSetHero : l10n.photoProcessing),
          style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: Key('hero-delete-${photo.id}'),
              tooltip: l10n.photoDelete,
              onPressed: () => _delete(context, ref, photo),
              icon: Icon(Icons.delete_outline, color: colors.onSurfaceVariant),
            ),
            Icon(
              photo.isHero ? Icons.star : Icons.star_border,
              color: photo.isHero ? scheme.primary : colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
