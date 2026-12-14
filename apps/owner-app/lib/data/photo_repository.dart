// Photo upload + management (TASK-MOB-004, PRD §6.3).
//
// Flow (TASK-BACK-003): the `photo-upload` edge function creates the `photos`
// row (cap-checked, max 12) and returns a signed upload URL; the client PUTs
// the compressed bytes with `uploadBinaryToSignedUrl`; a storage webhook then
// queues the worker (TASK-WRK-002), which writes responsive variants back to
// `photos.variants` and the public `assets` bucket. The photos row existing
// before the bytes do is what makes failed uploads retryable (AC3): retry is
// cancel (delete the row) + begin (fresh signed URL) + put again.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import 'photo_models.dart';

/// §6.3: client compresses to a 1600 px long edge, quality ~80, before upload.
const int kPhotoLongEdge = 1600;
const int kPhotoQuality = 80;

/// Thrown by [PhotoRepository.beginUpload] when the 12-photo cap is hit —
/// both the friendly pre-check (409) and the trigger backstop map here.
class PhotoCapReached implements Exception {
  const PhotoCapReached();
}

// ===== Seams =====
// The real picker/compressor run platform plugins; widget tests inject fakes
// (same pattern as NotificationProbe/TokenSource in TASK-MOB-008).

/// In-app camera or gallery (AC1). Returns the picked file path, or null when
/// the user cancelled.
abstract class PhotoPicker {
  Future<String?> pickFromCamera();
  Future<String?> pickFromGallery();
}

class PluginPhotoPicker implements PhotoPicker {
  final ImagePicker _picker = ImagePicker();

  @override
  Future<String?> pickFromCamera() async =>
      (await _picker.pickImage(source: ImageSource.camera))?.path;

  @override
  Future<String?> pickFromGallery() async =>
      (await _picker.pickImage(source: ImageSource.gallery))?.path;
}

/// Client-side compression (AC2): long edge 1600, JPEG q≈80. EXIF stripping
/// beyond what this does is the worker's job (§6.3).
abstract class PhotoCompressor {
  Future<Uint8List> compress(String path);
}

/// §6.3 target box: longest edge exactly [longEdge], aspect preserved,
/// never upscale (small originals keep their size — the worker does too).
(int, int) computeTargetDimensions(int width, int height, {int longEdge = kPhotoLongEdge}) {
  final longest = width > height ? width : height;
  if (longest <= longEdge) return (width, height);
  return ((width * longEdge / longest).round(), (height * longEdge / longest).round());
}

class PluginPhotoCompressor implements PhotoCompressor {
  @override
  Future<Uint8List> compress(String path) async {
    // Decode once for the true dimensions, then let the plugin scale so the
    // LONG edge lands on 1600 (compressWithFile's width/height are separate
    // constraints — pre-computing keeps aspect ratio exact).
    final dims = await _dimensions(path);
    final target = computeTargetDimensions(dims.$1, dims.$2);
    final result = await FlutterImageCompress.compressWithFile(
      path,
      minWidth: target.$1,
      minHeight: target.$2,
      quality: kPhotoQuality,
      format: CompressFormat.jpeg,
    );
    if (result == null) {
      throw StateError('image compression returned no data: $path');
    }
    return result;
  }

  Future<(int, int)> _dimensions(String path) async {
    final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
    final frame = await codec.getNextFrame();
    final dims = (frame.image.width, frame.image.height);
    frame.image.dispose();
    codec.dispose();
    return dims;
  }
}

// ===== Repository =====

/// A signed upload slot created by the edge function. Valid ~10 minutes;
/// retry always re-begins rather than reusing a possibly-expired token.
class PhotoUploadTicket {
  const PhotoUploadTicket({required this.photoId, required this.storageKey, required this.token});

  final String photoId;
  final String storageKey;
  final String token;
}

abstract class PhotoRepository {
  Future<List<Photo>> list(String businessId);

  /// Creates the `photos` row + signed URL. Throws [PhotoCapReached] at 12.
  Future<PhotoUploadTicket> beginUpload({required String businessId, String? altText});

  Future<void> putOriginal(PhotoUploadTicket ticket, Uint8List bytes);

  /// Deletes the dangling row of a failed/abandoned upload (RLS owner delete;
  /// the storage object itself is service-only cleanup, migration 40).
  Future<void> cancelUpload(PhotoUploadTicket ticket);

  /// Exclusive hero (AC4): this photo on, every other one off.
  Future<void> setHero(String businessId, String photoId);

  Future<void> updateAlt(String businessId, String photoId, String? altText);

  /// Persists display order (AC4): sort = index for each id, in order.
  Future<void> reorder(String businessId, List<String> photoIdsInOrder);

  Future<void> delete(String businessId, String photoId);
}

class SupabasePhotoRepository implements PhotoRepository {
  SupabasePhotoRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Photo>> list(String businessId) async {
    final rows = await _client.from('photos').select().eq('business_id', businessId).order('sort');
    return rows.map(Photo.fromMap).toList();
  }

  @override
  Future<PhotoUploadTicket> beginUpload({required String businessId, String? altText}) async {
    final res = await _client.functions.invoke(
      'photo-upload',
      body: {'business_id': businessId, if (altText != null) 'alt_text': altText},
    );
    final data = Map<String, dynamic>.from(res.data as Map);
    if (data['error'] == 'photo_cap_reached') throw const PhotoCapReached();
    return PhotoUploadTicket(
      photoId: data['photo_id'] as String,
      storageKey: data['storage_key'] as String,
      token: data['token'] as String,
    );
  }

  @override
  Future<void> putOriginal(PhotoUploadTicket ticket, Uint8List bytes) => _client.storage
      .from('photos')
      .uploadBinaryToSignedUrl(ticket.storageKey, ticket.token, bytes);

  @override
  Future<void> cancelUpload(PhotoUploadTicket ticket) async {
    await _client.from('photos').delete().eq('id', ticket.photoId);
  }

  @override
  Future<void> setHero(String businessId, String photoId) async {
    await _client.from('photos').update({'is_hero': true}).eq('id', photoId);
    // Clear the rest; two statements under owner RLS keep this simple.
    await _client
        .from('photos')
        .update({'is_hero': false})
        .eq('business_id', businessId)
        .neq('id', photoId)
        .eq('is_hero', true);
  }

  @override
  Future<void> updateAlt(String businessId, String photoId, String? altText) =>
      _client.from('photos').update({'alt_text': altText}).eq('id', photoId);

  @override
  Future<void> reorder(String businessId, List<String> photoIdsInOrder) async {
    for (var i = 0; i < photoIdsInOrder.length; i++) {
      await _client.from('photos').update({'sort': i}).eq('id', photoIdsInOrder[i]);
    }
  }

  @override
  Future<void> delete(String businessId, String photoId) =>
      _client.from('photos').delete().eq('id', photoId);
}

// ===== Providers =====

/// Supabase base URL for public `assets` links (AC5). Comes from the app
/// config (never hardcoded, §4.3); tests override this provider directly.
final supabaseUrlProvider = Provider<String>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return 'https://demo.invalid';
  return ref.watch(configProvider).valueOrNull?.supabaseUrl ?? '';
});

final photoPickerProvider = Provider<PhotoPicker>((ref) => PluginPhotoPicker());

final photoCompressorProvider = Provider<PhotoCompressor>((ref) => PluginPhotoCompressor());

final photoRepositoryProvider = Provider<PhotoRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoPhotoRepository(demo.store);
  return SupabasePhotoRepository(Supabase.instance.client);
});

final photosProvider = FutureProvider.autoDispose.family<List<Photo>, String>((
  ref,
  businessId,
) async {
  return ref.watch(photoRepositoryProvider).list(businessId);
});
