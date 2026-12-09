// Site content models (TASK-MOB-005): the AI draft the owner reviews.
// Mirrors the generate-content edge function's zod schema exactly
// (supabase/functions/generate-content/index.ts) — keep both in sync.
Map<String, dynamic> _strMap(Object? v) =>
    v == null ? const {} : Map<String, dynamic>.from(v as Map);

class SiteServiceItem {
  const SiteServiceItem({required this.name, this.description = ''});

  factory SiteServiceItem.fromDb(Object? v) {
    final m = _strMap(v);
    return SiteServiceItem(
      name: (m['name'] ?? '') as String,
      description: (m['description'] ?? '') as String,
    );
  }

  final String name;
  final String description;

  Map<String, dynamic> toJson() => {'name': name, 'description': description};
}

class SiteContent {
  const SiteContent({
    required this.headline,
    required this.about,
    required this.services,
    required this.seoTitle,
    required this.metaDescription,
    required this.quickAnswers,
  });

  factory SiteContent.fromJson(Map<String, dynamic> j) => SiteContent(
        headline: (j['headline'] ?? '') as String,
        about: (j['about'] ?? '') as String,
        services: ((j['services'] ?? const []) as List)
            .map(SiteServiceItem.fromDb)
            .toList(),
        seoTitle: (j['seo_title'] ?? '') as String,
        metaDescription: (j['meta_description'] ?? '') as String,
        quickAnswers: ((j['quick_answers'] ?? const []) as List)
            .map((e) => e as String)
            .toList(),
      );

  final String headline;
  final String about;
  final List<SiteServiceItem> services;
  final String seoTitle;
  final String metaDescription;
  final List<String> quickAnswers;

  Map<String, dynamic> toJson() => {
        'headline': headline,
        'about': about,
        'services': services.map((s) => s.toJson()).toList(),
        'seo_title': seoTitle,
        'meta_description': metaDescription,
        'quick_answers': quickAnswers,
      };

  SiteContent copyWith({
    String? headline,
    String? about,
    List<SiteServiceItem>? services,
    String? seoTitle,
    String? metaDescription,
    List<String>? quickAnswers,
  }) =>
      SiteContent(
        headline: headline ?? this.headline,
        about: about ?? this.about,
        services: services ?? this.services,
        seoTitle: seoTitle ?? this.seoTitle,
        metaDescription: metaDescription ?? this.metaDescription,
        quickAnswers: quickAnswers ?? this.quickAnswers,
      );

  /// Field-level diff vs [other] — used by the regenerate confirm dialog
  /// (AC3: never overwrite owner edits without confirmation).
  List<String> changedSections(SiteContent other) => [
        if (headline != other.headline) 'headline',
        if (about != other.about) 'about',
        if (seoTitle != other.seoTitle) 'seo_title',
        if (metaDescription != other.metaDescription) 'meta_description',
        if (quickAnswers.join('|') != other.quickAnswers.join('|'))
          'quick_answers',
        if (services.length != other.services.length ||
            _serviceFingerprint(services) !=
                _serviceFingerprint(other.services))
          'services',
      ];

  static String _serviceFingerprint(List<SiteServiceItem> list) =>
      list.map((s) => '${s.name}=${s.description}').join('#');
}

/// Errors surfaced by the generate edge function, localized in the screen.
class SiteGenException implements Exception {
  SiteGenException(this.code, this.statusCode);

  /// `daily_cap_reached` | `provider_error` | `not_configured` | `network`
  final String code;
  final int statusCode;

  bool get isCapExceeded => code == 'daily_cap_reached';

  @override
  String toString() => 'SiteGenException($code, $statusCode)';
}
