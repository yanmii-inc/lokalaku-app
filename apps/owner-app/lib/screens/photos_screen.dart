// Photo manager (TASK-MOB-004, PRD §6.3): pick → compress → upload with
// retry, reorder, delete, exclusive hero, editable alt text. Processed
// variants (480/800/1200 + WebP, written by the worker) render from the
// public `assets` bucket; unprocessed photos show a processing state.
//
// TASK-MOB-049: Counterline tonal cards, hairline rings, typography tokens
// and pill add actions. Behaviour, keys and photo states are unchanged.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/photo_models.dart';
import '../data/photo_repository.dart';
import '../design_system/design_system.dart';
import '../l10n/app_localizations.dart';

enum _SlotState { compressing, uploading, failed }

class _UploadSlot {
  _UploadSlot(this.id, this.path, this.bytes);

  final int id;
  final String path;
  Uint8List bytes;
  PhotoUploadTicket? ticket;
  _SlotState state = _SlotState.compressing;
}

class PhotosScreen extends ConsumerStatefulWidget {
  const PhotosScreen({super.key, required this.businessId});

  final String businessId;

  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  final List<_UploadSlot> _slots = [];
  int _nextSlotId = 1;
  List<Photo> _photos = const [];
  Timer? _pollTimer;

  static const _maxPhotos = 12;

  PhotoRepository get _repo => ref.read(photoRepositoryProvider);

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _syncPollTimer() {
    final hasPending = _photos.any((photo) => !photo.isProcessed);
    if (hasPending && _pollTimer == null) {
      // The worker processes uploaded originals asynchronously; refresh until
      // every pending row has its public variants.
      _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (!mounted) return;
        ref.invalidate(photosProvider(widget.businessId));
      });
    } else if (!hasPending && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final async = ref.watch(photosProvider(widget.businessId));
    // Keep a local copy for optimistic reorder while the provider refreshes.
    // Logo rows are managed from the brand card, never from the gallery.
    ref.listen(photosProvider(widget.businessId), (_, next) {
      next.whenData((photos) {
        _photos = photos.where((photo) => !photo.isLogo).toList();
      });
    });
    final loaded = async.valueOrNull;
    if (loaded != null) {
      _photos = loaded.where((photo) => !photo.isLogo).toList();
    }
    _syncPollTimer();

    final atCap = _photos.length >= _maxPhotos;
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final empty = _photos.isEmpty && _slots.isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.photosTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: AppSurface(
              tone: AppSurfaceTone.quiet,
              radius: AppRadii.md,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  CounterlineIcon(CounterlineIcons.photo, size: 18, color: scheme.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${_photos.length}/$_maxPhotos',
                    key: const Key('photos-count'),
                    style: AppTypography.monoMd.copyWith(color: colors.onSurface),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.photosReorderHint,
                      style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: empty
                ? Center(
                    child: AppEmptyState(
                      key: const Key('photos-empty'),
                      counterlineIcon: CounterlineIcons.photo,
                      title: l10n.previewNoPhotos,
                    ),
                  )
                : ReorderableListView(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    // onReorderItem's newIndex is already adjusted for the
                    // removed item (onReorder is deprecated in 3.44).
                    onReorderItem: _onReorder,
                    children: [
                      for (var i = 0; i < _photos.length; i++) _tile(i, l10n),
                      for (var i = 0; i < _slots.length; i++) _slotTile(i, l10n),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: atCap
                ? AppSurface(
                    tone: AppSurfaceTone.attention,
                    radius: AppRadii.md,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        CounterlineIcon(
                          CounterlineIcons.photo,
                          size: 18,
                          color: colors.onSecondaryContainer,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.photosCap,
                            key: const Key('photos-cap'),
                            style: AppTypography.bodySm.copyWith(
                              color: colors.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: AppPillButton(
                          key: const Key('photos-add-camera'),
                          label: l10n.photosAddCamera,
                          icon: Icons.photo_camera_outlined,
                          expand: true,
                          onPressed: () => _addPhoto(fromCamera: true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppPillButton(
                          key: const Key('photos-add-gallery'),
                          label: l10n.photosAddGallery,
                          icon: Icons.photo_outlined,
                          expand: true,
                          onPressed: () => _addPhoto(fromCamera: false),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tile(int i, AppLocalizations l10n) {
    final photo = _photos[i];
    final url = photo.publicUrl(ref.read(assetBaseUrlProvider));
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      key: ValueKey(photo.id),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppSurface(
        radius: AppRadii.xxl,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        child: ListTile(
          contentPadding: EdgeInsets.zero,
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
            photo.altText ?? '#${i + 1}',
            key: Key('photo-title-$i'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelLg.copyWith(color: colors.onSurface),
          ),
          subtitle: Text(
            !photo.isProcessed
                ? l10n.photoProcessing
                : (photo.altText == null ? l10n.photoAltHint : ''),
            key: Key('photo-subtitle-$i'),
            style: AppTypography.bodySm.copyWith(color: colors.onSurfaceVariant),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: Key('photo-hero-$i'),
                tooltip: l10n.photoSetHero,
                onPressed: () => _setHero(photo),
                icon: Icon(
                  photo.isHero ? Icons.star : Icons.star_border,
                  color: photo.isHero ? scheme.primary : colors.onSurfaceVariant,
                ),
              ),
              IconButton(
                key: Key('photo-alt-$i'),
                tooltip: l10n.photoAltEdit,
                onPressed: () => _editAlt(photo),
                icon: Icon(Icons.edit_outlined, color: colors.onSurfaceVariant),
              ),
              IconButton(
                key: Key('photo-delete-$i'),
                tooltip: l10n.photoDelete,
                onPressed: () => _delete(photo),
                icon: Icon(Icons.delete_outline, color: colors.onSurfaceVariant),
              ),
              ReorderableDragStartListener(
                key: Key('photo-drag-$i'),
                index: i,
                child: Icon(Icons.drag_indicator, color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slotTile(int i, AppLocalizations l10n) {
    final slot = _slots[i];
    final keyPart = slot.ticket?.photoId ?? 'slot-${slot.id}';
    final colors = context.counterlineColors;
    final scheme = Theme.of(context).colorScheme;
    final failed = slot.state == _SlotState.failed;
    return Padding(
      key: ValueKey('slot-${slot.id}'),
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppSurface(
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
            key: Key('upload-state-$keyPart'),
            style: AppTypography.labelLg.copyWith(color: failed ? scheme.error : colors.onSurface),
          ),
          trailing: failed
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: Key('upload-retry-$i'),
                      tooltip: l10n.uploadRetry,
                      onPressed: () => _retry(slot),
                      icon: Icon(Icons.refresh, color: scheme.primary),
                    ),
                    IconButton(
                      key: Key('upload-cancel-$i'),
                      tooltip: l10n.uploadCancel,
                      onPressed: () => _cancel(slot),
                      icon: Icon(Icons.close, color: colors.onSurfaceVariant),
                    ),
                  ],
                )
              : null,
        ),
      ),
    );
  }

  // ===== Mutations =====

  Future<void> _addPhoto({required bool fromCamera}) async {
    final l10n = AppLocalizations.of(context)!;
    // Slots count toward the cap: each carries a photos row server-side.
    if (_photos.length + _slots.length >= _maxPhotos) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.photosCap)));
      return;
    }
    final picker = ref.read(photoPickerProvider);
    final path = await (fromCamera ? picker.pickFromCamera() : picker.pickFromGallery());
    if (path == null || !mounted) return;

    final slot = _UploadSlot(_nextSlotId++, path, Uint8List(0));
    setState(() => _slots.add(slot));
    await _compressAndUpload(slot, path);
  }

  Future<void> _compressAndUpload(_UploadSlot slot, String path) async {
    setState(() => slot.state = _SlotState.compressing);
    try {
      slot.bytes = await ref.read(photoCompressorProvider).compress(path);
    } catch (error) {
      debugPrint('Photo compress failed: $error');
      if (!mounted) return;
      setState(() => slot.state = _SlotState.failed);
      return;
    }
    await _beginAndPut(slot);
  }

  Future<void> _beginAndPut(_UploadSlot slot) async {
    if (slot.bytes.isEmpty) {
      setState(() => slot.state = _SlotState.failed);
      return;
    }
    setState(() => slot.state = _SlotState.uploading);
    try {
      slot.ticket = await _repo.beginUpload(businessId: widget.businessId);
      await _repo.putOriginal(slot.ticket!, slot.bytes);
    } on PhotoCapReached {
      _dropSlot(slot);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.photosCap)));
      return;
    } catch (error) {
      debugPrint('Photo upload failed: $error');
      if (!mounted) return;
      setState(() => slot.state = _SlotState.failed);
      return;
    }
    _dropSlot(slot);
    ref.invalidate(photosProvider(widget.businessId));
  }

  Future<void> _retry(_UploadSlot slot) async {
    // A fresh signed URL each retry: the old one may have expired, so the
    // dangling row goes first (cancelUpload) and begin runs again (AC3).
    final stale = slot.ticket;
    if (stale != null) {
      try {
        await _repo.cancelUpload(stale);
      } catch (_) {
        // Row cleanup is best-effort; the cap pre-check tolerates it.
      }
      slot.ticket = null;
    }
    if (slot.bytes.isEmpty) {
      // Compression failed before any row existed; retry from the picked
      // source instead of uploading zero bytes to a fresh ticket.
      await _compressAndUpload(slot, slot.path);
      return;
    }
    await _beginAndPut(slot);
  }

  Future<void> _cancel(_UploadSlot slot) async {
    final ticket = slot.ticket;
    if (ticket != null) {
      try {
        await _repo.cancelUpload(ticket);
      } catch (_) {
        // Keep the slot removable even if the row delete fails.
      }
    }
    _dropSlot(slot);
  }

  void _dropSlot(_UploadSlot slot) {
    if (!mounted) return;
    setState(() => _slots.remove(slot));
  }

  Future<void> _setHero(Photo photo) async {
    await _repo.setHero(widget.businessId, photo.id);
    ref.invalidate(photosProvider(widget.businessId));
  }

  Future<void> _editAlt(Photo photo) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: photo.altText ?? '');
    final saved = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        final colors = context.counterlineColors;
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.photoAltEdit,
                style: AppTypography.headlineMd.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('photo-alt-field'),
                controller: controller,
                decoration: InputDecoration(hintText: l10n.photoAltHint),
                maxLength: 300,
                autofocus: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppPrimaryButton(
                key: const Key('photo-alt-save'),
                label: l10n.photoAltSave,
                onPressed: () => Navigator.of(context).pop(controller.text.trim()),
              ),
            ],
          ),
        );
      },
    );
    if (saved == null || !mounted) return;
    await _repo.updateAlt(widget.businessId, photo.id, saved.isEmpty ? null : saved);
    ref.invalidate(photosProvider(widget.businessId));
  }

  Future<void> _delete(Photo photo) async {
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
            key: const Key('photo-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.photoDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _repo.delete(widget.businessId, photo.id);
    if (!mounted) return;
    ref.invalidate(photosProvider(widget.businessId));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.photoDeleted)));
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    setState(() {
      final moved = _photos.removeAt(oldIndex);
      _photos.insert(newIndex, moved);
    });
    await _repo.reorder(widget.businessId, _photos.map((p) => p.id).toList());
    ref.invalidate(photosProvider(widget.businessId));
  }
}
