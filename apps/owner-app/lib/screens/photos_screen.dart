// Photo manager (TASK-MOB-004, PRD §6.3): pick → compress → upload with
// retry, reorder, delete, exclusive hero, editable alt text. Processed
// variants (480/800/1200 + WebP, written by the worker) render from the
// public `assets` bucket; unprocessed photos show a processing state.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/photo_models.dart';
import '../data/photo_repository.dart';
import '../l10n/app_localizations.dart';

enum _SlotState { compressing, uploading, failed }

class _UploadSlot {
  _UploadSlot(this.id, this.bytes);

  final int id;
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

  static const _maxPhotos = 12;

  PhotoRepository get _repo => ref.read(photoRepositoryProvider);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final async = ref.watch(photosProvider(widget.businessId));
    // Keep a local copy for optimistic reorder while the provider refreshes.
    ref.listen(photosProvider(widget.businessId), (_, next) {
      next.whenData((photos) => _photos = photos);
    });
    _photos = async.valueOrNull ?? _photos;

    final atCap = _photos.length >= _maxPhotos;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.photosTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text('${_photos.length}/$_maxPhotos',
                    key: const Key('photos-count')),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(l10n.photosReorderHint,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
          ),
          Expanded(
            child: ReorderableListView(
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
            padding: const EdgeInsets.all(16),
            child: atCap
                ? Text(l10n.photosCap, key: const Key('photos-cap'))
                : Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const Key('photos-add-camera'),
                          onPressed: () => _addPhoto(fromCamera: true),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(l10n.photosAddCamera),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const Key('photos-add-gallery'),
                          onPressed: () => _addPhoto(fromCamera: false),
                          icon: const Icon(Icons.photo_outlined),
                          label: Text(l10n.photosAddGallery),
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
    final url = photo.publicUrl(ref.read(supabaseUrlProvider));
    return Card(
      key: ValueKey(photo.id),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 56,
            height: 56,
            child: photo.isProcessed && url != null
                ? Image.network(url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image_outlined))
                : const Center(child: Icon(Icons.hourglass_bottom, size: 24)),
          ),
        ),
        title: Text(photo.altText ?? '#${i + 1}',
            key: Key('photo-title-$i')),
        subtitle: Text(
          !photo.isProcessed
              ? l10n.photoProcessing
              : (photo.altText == null ? l10n.photoAltHint : ''),
          key: Key('photo-subtitle-$i'),
        ),
        trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: Key('photo-hero-$i'),
                tooltip: l10n.photoSetHero,
                onPressed: () => _setHero(photo),
                icon: Icon(photo.isHero ? Icons.star : Icons.star_border,
                    color: photo.isHero
                        ? Theme.of(context).colorScheme.primary
                        : null),
              ),
              IconButton(
                key: Key('photo-alt-$i'),
                tooltip: l10n.photoAltEdit,
                onPressed: () => _editAlt(photo),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: Key('photo-delete-$i'),
                tooltip: l10n.photoDelete,
                onPressed: () => _delete(photo),
                icon: const Icon(Icons.delete_outline),
              ),
              ReorderableDragStartListener(
                key: Key('photo-drag-$i'),
                index: i,
                child: const Icon(Icons.drag_indicator),
              ),
            ],
        ),
      ),
    );
  }

  Widget _slotTile(int i, AppLocalizations l10n) {
    final slot = _slots[i];
    final keyPart = slot.ticket?.photoId ?? 'slot-${slot.id}';
    return Card(
      key: ValueKey('slot-${slot.id}'),
      child: ListTile(
        leading: SizedBox(
          width: 56,
          height: 56,
          child: Center(
            child: slot.state == _SlotState.failed
                ? Icon(Icons.error_outline,
                    color: Theme.of(context).colorScheme.error)
                : const CircularProgressIndicator(),
          ),
        ),
        title: Text(
          slot.state == _SlotState.failed
              ? l10n.uploadFailed
              : l10n.photoUploading,
          key: Key('upload-state-$keyPart'),
        ),
        trailing: slot.state == _SlotState.failed
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  key: Key('upload-retry-$i'),
                  tooltip: l10n.uploadRetry,
                  onPressed: () => _retry(slot),
                  icon: const Icon(Icons.refresh),
                ),
                IconButton(
                  key: Key('upload-cancel-$i'),
                  tooltip: l10n.uploadCancel,
                  onPressed: () => _cancel(slot),
                  icon: const Icon(Icons.close),
                ),
              ])
            : null,
      ),
    );
  }

  // ===== Mutations =====

  Future<void> _addPhoto({required bool fromCamera}) async {
    final l10n = AppLocalizations.of(context)!;
    // Slots count toward the cap: each carries a photos row server-side.
    if (_photos.length + _slots.length >= _maxPhotos) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.photosCap)));
      return;
    }
    final picker = ref.read(photoPickerProvider);
    final path = await (fromCamera
        ? picker.pickFromCamera()
        : picker.pickFromGallery());
    if (path == null || !mounted) return;

    final slot = _UploadSlot(_nextSlotId++, Uint8List(0));
    setState(() => _slots.add(slot));
    await _compressAndUpload(slot, path);
  }

  Future<void> _compressAndUpload(_UploadSlot slot, String path) async {
    setState(() => slot.state = _SlotState.compressing);
    try {
      slot.bytes = await ref.read(photoCompressorProvider).compress(path);
    } catch (_) {
      if (!mounted) return;
      setState(() => slot.state = _SlotState.failed);
      return;
    }
    await _beginAndPut(slot);
  }

  Future<void> _beginAndPut(_UploadSlot slot) async {
    setState(() => slot.state = _SlotState.uploading);
    try {
      slot.ticket = await _repo.beginUpload(businessId: widget.businessId);
      await _repo.putOriginal(slot.ticket!, slot.bytes);
    } on PhotoCapReached {
      _dropSlot(slot);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.photosCap)));
      return;
    } catch (_) {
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
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.photoAltEdit,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              key: const Key('photo-alt-field'),
              controller: controller,
              decoration: InputDecoration(hintText: l10n.photoAltHint),
              maxLength: 300,
              autofocus: true,
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('photo-alt-save'),
              onPressed: () =>
                  Navigator.of(context).pop(controller.text.trim()),
              child: Text(l10n.photoAltSave),
            ),
          ],
        ),
      ),
    );
    if (saved == null || !mounted) return;
    await _repo.updateAlt(
        widget.businessId, photo.id, saved.isEmpty ? null : saved);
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.photoDeleted)));
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    setState(() {
      final moved = _photos.removeAt(oldIndex);
      _photos.insert(newIndex, moved);
    });
    await _repo.reorder(
        widget.businessId, _photos.map((p) => p.id).toList());
    ref.invalidate(photosProvider(widget.businessId));
  }
}
