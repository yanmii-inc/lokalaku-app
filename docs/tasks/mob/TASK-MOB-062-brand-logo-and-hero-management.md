---
id: TASK-MOB-062
title: "Separate logo and hero update flows from the photo gallery"
milestone: M002
prd_ref: "REQ-MOB-004"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-BACK-019
assigned_to: null
---

# TASK-MOB-062: Separate logo and hero update flows from the photo gallery

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening
> **Backend dependency:** private `TASK-BACK-019`
> **Companion task:** public `TASK-WEB-020`

---

## Objective

Make the Shop Presence brand card reflect the real uploaded hero and logo, with dedicated single-image update flows instead of sending both buttons to the multi-photo gallery manager.

---

## Context

Shop Presence currently shows a hardcoded `assets/shop/hero.jpg` and a glasses icon; both `Ganti Foto Utama` and `Ganti Logo` open `PhotosScreen`. The backend now has an exclusive `is_logo` photo and an exclusive gallery `is_hero` flag. Logo is one image per business; hero is one selected image (choose from gallery or upload a new one); gallery remains the multi-photo manager.

---

## Acceptance Criteria

- [x] AC1: `ShopPresenceView` watches `photosProvider(businessId)`; hero renders the selected `is_hero` gallery photo (or first gallery photo) once processed, else the bundled fallback asset; the logo circle renders the processed `is_logo` photo, else the fallback icon. Pending uploads refresh automatically (bounded polling while pending) and disappear from the UI when variants arrive.
- [x] AC2: `Ganti Logo` opens a dedicated single-image logo flow (camera or gallery pick → compress → upload with `is_logo: true`), shows progress/failure with retry/cancel that never uploads empty bytes, and returning refreshes the brand card logo. It never opens the multi-photo gallery manager.
- [x] AC3: `Ganti Foto Utama` opens a dedicated hero selector listing gallery photos to set as exclusive hero, plus camera/gallery upload of a new hero; upload errors/cap reached surface clearly and can retry/cancel; returning refreshes the brand card hero.
- [x] AC4: Gallery `PhotosScreen` filters out logo rows from the count/list/reorder while preserving existing gallery upload, retry, hero star, alt, reorder, delete, and cap behavior. Widget tests cover brand card rendering, logo upload, hero select/upload, and gallery filtering; `flutter analyze` passes.

---

## Technical Notes

- Files: `lib/data/photo_models.dart` (`isLogo`), `lib/data/photo_repository.dart` (`beginUpload(isLogo:)`, ticket flag), `lib/demo/demo_repositories.dart`, `lib/features/shop/shop_presence.dart`, `lib/screens/photos_screen.dart`, new brand image screens, `lib/l10n/app_{en,id}.arb` (then `flutter gen-l10n`), `test/shop_presence_test.dart`, `test/photos_screen_test.dart`, `test/fakes.dart`.
- Reuse `PhotoPicker`, `PhotoCompressor`, `PhotoRepository`, and `photosProvider`; do not bypass compression or the existing presigned/proxy upload contract.
- Run after completing: `flutter analyze` and targeted tests (`test/photos_screen_test.dart test/photo_models_test.dart test/shop_presence_test.dart test/shop_account_test.dart test/rust_api_client_test.dart`).

---

## Out of Scope

- Backend schema/API changes (private `TASK-BACK-019`).
- Tenant-site rendering (public `TASK-WEB-020`).
- Realtime events replacing polling (TASK-MOB-061).

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
