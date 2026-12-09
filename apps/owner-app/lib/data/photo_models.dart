// Photo domain model (TASK-MOB-004, PRD §6.3). A row from `photos` plus the
// worker's variant write-back (`photos.variants`, migration 40):
// {"480": {"jpg": "<biz>/<photo>/480.jpg", "webp": "..."}, "800": ..., "1200": ...}
// Variant paths are relative to the public `assets` bucket.
class Photo {
  const Photo({
    required this.id,
    required this.storageKey,
    required this.sort,
    required this.isHero,
    this.altText,
    this.variants = const {},
  });

  final String id;
  final String storageKey;
  final String? altText;
  final int sort;
  final bool isHero;

  /// width -> public asset path, webp preferred when both formats exist.
  final Map<String, String> variants;

  /// Empty until the worker finishes (AC5: show a processing state before).
  bool get isProcessed => variants.isNotEmpty;

  /// Mid-size webp first: 800 is sharp enough on phones and light on data.
  String? get displayPath =>
      variants['800'] ?? variants['1200'] ?? variants['480'];

  String? publicUrl(String supabaseUrl) {
    final path = displayPath;
    if (path == null) return null;
    return '$supabaseUrl/storage/v1/object/public/assets/$path';
  }

  factory Photo.fromMap(Map<String, dynamic> m) {
    final raw = m['variants'];
    final variants = <String, String>{};
    if (raw is Map) {
      raw.forEach((width, formats) {
        if (formats is Map) {
          final webp = formats['webp'];
          final jpg = formats['jpg'];
          if (webp is String) {
            variants[width.toString()] = webp;
          } else if (jpg is String) {
            variants[width.toString()] = jpg;
          }
        }
      });
    }
    return Photo(
      id: m['id'] as String,
      storageKey: m['storage_key'] as String,
      altText: m['alt_text'] as String?,
      sort: (m['sort'] as num?)?.toInt() ?? 0,
      isHero: (m['is_hero'] as bool?) ?? false,
      variants: variants,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Photo &&
      other.id == id &&
      other.storageKey == storageKey &&
      other.altText == altText &&
      other.sort == sort &&
      other.isHero == isHero &&
      other.variants == variants;

  @override
  int get hashCode => Object.hash(id, storageKey, altText, sort, isHero, variants);
}
