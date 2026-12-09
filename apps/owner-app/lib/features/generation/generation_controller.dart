// Generation + review state (TASK-MOB-005). The draft lives here (local
// only) until the owner confirms review and saves to sites.content_json.
// The gate: publish stays disabled until reviewed AND no unsaved edits
// (AC2). Owner edits mark [editedFields]; a regenerate that would clobber
// one reports it so the screen can confirm (AC3).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/site_content_models.dart';
import '../../data/site_content_repository.dart';

class GenerationState {
  const GenerationState({
    this.draft,
    this.busy = false,
    this.regenerating,
    this.reviewed = false,
    this.editedFields = const {},
    this.errorCode,
    this.saved = false,
  });

  final SiteContent? draft;
  final bool busy;
  final String? regenerating; // section key while a per-section call runs
  final bool reviewed;
  final Set<String> editedFields; // sections the owner touched
  final String? errorCode; // SiteGenException.code
  final bool saved;

  /// Review gate (AC2): publish requires confirmation AND a clean save.
  bool get canPublish => reviewed && saved;

  bool get hasUnsavedEdits => editedFields.isNotEmpty;

  GenerationState copyWith({
    SiteContent? draft,
    bool? busy,
    String? regenerating,
    bool? reviewed,
    Set<String>? editedFields,
    String? errorCode,
    bool clearError = false,
    bool? saved,
  }) =>
      GenerationState(
        draft: draft ?? this.draft,
        busy: busy ?? this.busy,
        regenerating: regenerating,
        reviewed: reviewed ?? this.reviewed,
        editedFields: editedFields ?? this.editedFields,
        errorCode: clearError ? null : (errorCode ?? this.errorCode),
        saved: saved ?? this.saved,
      );
}

class GenerationController extends Notifier<GenerationState> {
  @override
  GenerationState build() => const GenerationState();

  void reset() => state = const GenerationState();

  Future<void> generate(String businessId) async {
    state = state.copyWith(busy: true, clearError: true);
    try {
      final repo = ref.read(siteContentRepositoryProvider);
      final content = await repo.generate(businessId);
      state = state.copyWith(
        draft: content,
        busy: false,
        reviewed: false, // every fresh generation requires re-review (§6.4)
        editedFields: const {},
        saved: false,
      );
    } on SiteGenException catch (e) {
      state = state.copyWith(busy: false, errorCode: e.code);
    }
  }

  /// Per-section regenerate (AC1/AC3). When the section was owner-edited the
  /// caller must pass confirmed=true after showing the diff dialog.
  Future<void> regenerateSection(
    String businessId,
    String section, {
    required bool confirmed,
  }) async {
    final current = state.draft;
    if (current == null) return;
    if (state.editedFields.contains(section) && !confirmed) return;

    state = state.copyWith(
      busy: true,
      regenerating: section,
      clearError: true,
    );
    try {
      final repo = ref.read(siteContentRepositoryProvider);
      final fresh = await repo.generate(businessId, force: true);
      final merged = _mergeSection(current, fresh, section);
      state = state.copyWith(
        draft: merged,
        busy: false,
        regenerating: null,
        reviewed: false,
        saved: false,
        editedFields: {...state.editedFields}..remove(section),
      );
    } on SiteGenException catch (e) {
      state = state.copyWith(
        busy: false,
        regenerating: null,
        errorCode: e.code,
      );
    }
  }

  /// Whether a regenerate on [section] would overwrite an owner edit (AC3).
  bool needsConfirm(String section) =>
      state.editedFields.contains(section);

  void editField(String section, SiteContent Function(SiteContent) mutate) {
    final current = state.draft;
    if (current == null) return;
    state = state.copyWith(
      draft: mutate(current),
      editedFields: {...state.editedFields, section},
      saved: false,
    );
  }

  /// Confirmed review + persist to sites.content_json + enqueue the build.
  Future<int?> confirmAndSave(String businessId) async {
    final current = state.draft;
    if (current == null) return null;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final repo = ref.read(siteContentRepositoryProvider);
      final jobId = await repo.saveAndEnqueueBuild(businessId, current);
      state = state.copyWith(busy: false, reviewed: true, saved: true);
      return jobId;
    } catch (e) {
      state = state.copyWith(busy: false, errorCode: 'save_failed');
      return null;
    }
  }

  void setReviewed(bool value) =>
      state = state.copyWith(reviewed: value);

  /// Section merge for per-section regeneration: only [section] is replaced.
  SiteContent _mergeSection(SiteContent base, SiteContent fresh, String s) {
    switch (s) {
      case 'headline':
        return base.copyWith(headline: fresh.headline);
      case 'about':
        return base.copyWith(about: fresh.about);
      case 'services':
        return base.copyWith(services: fresh.services);
      case 'seo':
        return base.copyWith(
          seoTitle: fresh.seoTitle,
          metaDescription: fresh.metaDescription,
        );
      case 'quick_answers':
        return base.copyWith(quickAnswers: fresh.quickAnswers);
      default:
        return base;
    }
  }
}

final generationProvider =
    NotifierProvider<GenerationController, GenerationState>(
  GenerationController.new,
);
