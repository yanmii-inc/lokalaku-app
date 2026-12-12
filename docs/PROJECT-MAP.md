# 🗺️ Lokalaku — Project Map (Public Repository)

> **The single place** where public-repository workflow values live: domain codes,
> commit scopes, paths, requirement prefixes, and test commands.
> Skills, hooks, and agent rules reference this file instead of hardcoding values.
>
> **When you add, rename, or remove an app/package: update this file first.**
>
> **Repository boundary:** This repository (`lokalaku`) owns the open client apps,
> public contracts, and product requirements (`PRD.md`). Hosted backend services,
> workers, admin dashboard, and operational infrastructure live in the separate
> private repository (`lokalaku-services`). See [`docs/open-core-strategy.md`](./open-core-strategy.md).

---

## Domain Codes (task IDs & paths)

| Code | Path | Task subfolder | REQ prefix |
|:---|:---|:---|:---|
| `WEB` | `apps/tenant-site/` (Astro site template + widget island; future discovery web surface) | `web/` | `REQ-WEB-` |
| `MOB` | `apps/owner-app/` (Flutter owner and staff mobile app) | `mob/` | `REQ-MOB-` |

---

## Commit Scopes

| Scope | Path | Owns |
|:---|:---|:---|
| `web` | `apps/tenant-site/` | Astro tenant website template + widget island |
| `mob` | `apps/owner-app/` | Flutter owner and staff app |
| `docs` | `docs/`, `PRD.md` | Public documentation, ADRs, product specs |
| `workspace` | root config files | Tooling, workspace config |

<!-- Keep in sync with `scope-enum` in `.commitlintrc.json` and `AGENTS.md`. -->

---

## Test & Lint Commands

| Area | Test command | Lint/format command |
|:---|:---|:---|
| `apps/tenant-site` | `cd apps/tenant-site && pnpm test` | `cd apps/tenant-site && pnpm lint && pnpm build` |
| `apps/owner-app` | `cd apps/owner-app && flutter test` | `cd apps/owner-app && flutter analyze` |

---

## Traceability Convention (quick reference)

- Requirement: `REQ-<PREFIX>-NNN` defined in [`PRD.md`](../PRD.md)
- Decision: `ADR-NNN` in `docs/adr/`
- Task: `TASK-<CODE>-NNN` (tracked in [`docs/tasks/TASK-INDEX.md`](./tasks/TASK-INDEX.md))
- Commit footers: `Implements: REQ-XX-NNN` · `See: ADR-NNN` · `Closes: #NNN`
