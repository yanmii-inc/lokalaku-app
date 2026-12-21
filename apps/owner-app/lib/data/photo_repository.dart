// Photo upload + management (TASK-MOB-004, PRD §6.3).
//
// Flow (TASK-BACK-003): the `photo-upload` edge function creates the `photos`
// row (cap-checked, max 12) and returns a signed upload URL; the client PUTs
// the compressed bytes with `uploadBinaryToSignedUrl`; a storage webhook then
// queues the worker (TASK-WRK-002), which writes responsive variants back to
// `photos.variants` and the public `assets` bucket. The photos row existing
// before the bytes do is what makes failed uploads retryable (AC3): retry is
// cancel (delete the row) + begin (fresh signed URL) + put again.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../demo/demo_mode.dart';
import '../demo/demo_repositories.dart';
import '../providers/config_provider.dart';
import '../services/rust_api_client.dart';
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
    // Read via XFile so the same path works for native files and the blob URL
    // returned by image_picker_for_web; dart:io File does not exist on web.
    final source = await XFile(path).readAsBytes();
    if (source.isEmpty) {
      throw StateError('image source is empty: $path');
    }
    // Decode once for the true dimensions, then let the plugin scale so the
    // LONG edge lands on 1600 (width/height are separate constraints —
    // pre-computing keeps aspect ratio exact).
    final dims = await _dimensions(source);
    final target = computeTargetDimensions(dims.$1, dims.$2);
    // compressWithList has a web implementation (canvas); compressWithFile
    // throws UnimplementedError on web.
    final result = await FlutterImageCompress.compressWithList(
      source,
      minWidth: target.$1,
      minHeight: target.$2,
      quality: kPhotoQuality,
      format: CompressFormat.jpeg,
    );
    if (result.isEmpty) {
      throw StateError('image compression returned no data: $path');
    }
    return result;
  }

  Future<(int, int)> _dimensions(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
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
  const PhotoUploadTicket({
    required this.photoId,
    required this.storageKey,
    required this.token,
    this.uploadUrl,
    this.uploadViaApi = false,
    this.isLogo = false,
  });

  final String photoId;
  final String storageKey;
  final String token;
  final String? uploadUrl;

  /// True when [uploadUrl] points at the API's authenticated upload proxy
  /// (non-HTTP storage, e.g. in-memory local dev) instead of a presigned
  /// self-authenticating S3 URL.
  final bool uploadViaApi;

  /// True when this upload is the single business logo, not a gallery photo.
  final bool isLogo;
}

abstract class PhotoRepository {
  Future<List<Photo>> list(String businessId);

  /// Creates the `photos` row + signed URL. Throws [PhotoCapReached] at 12.
  /// When [isLogo] is true the row is the single business logo instead of a
  /// gallery photo (cap-exempt, replaces the previous logo).
  Future<PhotoUploadTicket> beginUpload({
    required String businessId,
    String? altText,
    bool isLogo = false,
  });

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

/// Rust-backed photo management. The endpoint contract is owner-scoped so the
/// API can enforce the 12-photo cap and clear the exclusive hero atomically.
class RustPhotoRepository implements PhotoRepository {
  RustPhotoRepository(this._api);

  final RustApiClient _api;

  @override
  Future<List<Photo>> list(String businessId) async {
    final response = await _api.get('/businesses/$businessId/photos');
    final rows = response['photos'] as List<dynamic>? ?? const [];
    return rows.map((row) => Photo.fromMap(Map<String, dynamic>.from(row as Map))).toList();
  }

  @override
  Future<PhotoUploadTicket> beginUpload({
    required String businessId,
    String? altText,
    bool isLogo = false,
  }) async {
    final response = await _api.post(
      '/photo-upload',
      body: {
        'business_id': businessId,
        if (altText != null) 'alt_text': altText,
        if (isLogo) 'is_logo': true,
      },
    );
    return PhotoUploadTicket(
      photoId: response['photo_id'] as String,
      storageKey: response['storage_key'] as String,
      token: response['token'] as String? ?? '',
      uploadUrl: response['upload_url'] as String?,
      uploadViaApi: response['upload_via_api'] as bool? ?? false,
      isLogo: response['is_logo'] as bool? ?? isLogo,
    );
  }

  @override
  Future<void> putOriginal(PhotoUploadTicket ticket, Uint8List bytes) async {
    if (bytes.isEmpty) {
      throw StateError('Cannot upload empty photo original');
    }
    final url = ticket.uploadUrl;
    if (url == null || url.isEmpty) {
      throw StateError('Rust upload response missing upload_url');
    }
    final scheme = Uri.tryParse(url)?.scheme;
    if (scheme != 'http' && scheme != 'https') {
      throw StateError('Unsupported upload URL: $url');
    }
    await _api.putBytes(url, bytes, withAuth: ticket.uploadViaApi);
  }

  @override
  Future<void> cancelUpload(PhotoUploadTicket ticket) async =>
      _api.delete('/photos/${ticket.photoId}');

  @override
  Future<void> setHero(String businessId, String photoId) async =>
      _api.patch('/businesses/$businessId/photos/$photoId', body: {'is_hero': true});

  @override
  Future<void> updateAlt(String businessId, String photoId, String? altText) async =>
      _api.patch('/businesses/$businessId/photos/$photoId', body: {'alt_text': altText});

  @override
  Future<void> reorder(String businessId, List<String> photoIdsInOrder) async =>
      _api.post('/businesses/$businessId/photos/reorder', body: {'photo_ids': photoIdsInOrder});

  @override
  Future<void> delete(String businessId, String photoId) async =>
      _api.delete('/businesses/$businessId/photos/$photoId');
}

// ===== Providers =====

/// Public asset origin (AC5). Comes from app config; tests override this
/// provider directly.
final assetBaseUrlProvider = Provider<String>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return 'https://demo.invalid';
  final config = ref.watch(configProvider).valueOrNull;
  return config?.endpoints.assetsBaseUrl ?? config?.ownedApiBaseUrl ?? '';
});

final photoPickerProvider = Provider<PhotoPicker>((ref) => PluginPhotoPicker());

final photoCompressorProvider = Provider<PhotoCompressor>((ref) => PluginPhotoCompressor());

final photoRepositoryProvider = Provider<PhotoRepository>((ref) {
  final demo = ref.watch(demoSessionProvider);
  if (demo != null) return DemoPhotoRepository(demo.store);
  final rust = ref.watch(rustApiClientProvider);
  if (rust != null) return RustPhotoRepository(rust);
  return const UnavailablePhotoRepository();
});

class UnavailablePhotoRepository implements PhotoRepository {
  const UnavailablePhotoRepository();

  StateError get _error => StateError('Photo API is unavailable');

  @override
  Future<List<Photo>> list(String businessId) => Future.error(_error);

  @override
  Future<PhotoUploadTicket> beginUpload({
    required String businessId,
    String? altText,
    bool isLogo = false,
  }) => Future.error(_error);

  @override
  Future<void> putOriginal(PhotoUploadTicket ticket, Uint8List bytes) => Future.error(_error);

  @override
  Future<void> cancelUpload(PhotoUploadTicket ticket) => Future.error(_error);

  @override
  Future<void> setHero(String businessId, String photoId) => Future.error(_error);

  @override
  Future<void> updateAlt(String businessId, String photoId, String? altText) =>
      Future.error(_error);

  @override
  Future<void> reorder(String businessId, List<String> photoIdsInOrder) => Future.error(_error);

  @override
  Future<void> delete(String businessId, String photoId) => Future.error(_error);
}

final photosProvider = FutureProvider.autoDispose.family<List<Photo>, String>((
  ref,
  businessId,
) async {
  return ref.watch(photoRepositoryProvider).list(businessId);
});
