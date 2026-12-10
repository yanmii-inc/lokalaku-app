---
name: internal-capability-discovery
description: Find whether the current project already has the capability before any new implementation is generated. Surveys manifests, module boundaries, existing services, docs, and targeted symbols. Use when starting any feature, refactor, or "add X" request, when asked "do we already have...", "is there a helper for...", or before installing a dependency or building something new.
---

# Skill: Internal Capability Discovery

Principle: `principles/repository-discovery.md`.
Run this **before** external discovery and **before** writing code.

## Step 1 — Orient cheaply (never crawl the repo)

1. Read the dependency manifest(s): `package.json`, `pyproject.toml`, `go.mod`,
   `Cargo.toml`, `pubspec.yaml`, etc.
2. Read the project map (`docs/PROJECT-MAP.md`) and, if present, the
   architecture doc.
3. From the kit repo (or where installed) run:

   ```bash
   node tools/scripts/repo-survey.mjs .        # tree depth, manifests, readme headings
   ```

   If `graft` is configured, prefer `graft map` / `graft ask "<capability>"`.

Stop here if these already answer the question.

## Step 2 — Search by capability, not by guesswork

Search for the *behaviour* the requirement describes, under several names:

```bash
rg -n -i "rate.?limit|throttl" --glob '!**/node_modules/**' -m 3
rg -n "export (function|const|class) (\w+)" -g '!node_modules' -m 50   # API surface
```

Also check the obvious homes before assuming absence:

- shared/util/core packages and their public exports;
- existing endpoints, services, handlers, or jobs;
- configuration and environment wiring (the capability may exist but be off);
- migrations and schemas (the data model may already support it).

## Step 3 — Classify the finding

| Finding | Next step |
| :--- | :--- |
| Exact capability exists and is used | Reuse it. Cite `file:line` and stop. |
| Partial capability exists | Adapt/extend it; note what is missing. |
| Capability exists but is unused/dead | Confirm intent with the user before reviving it. |
| Nothing exists | Proceed to `repository-discovery` (external) |
| Ambiguous | Ask the user one concrete question; do not guess and build. |

## Step 4 — Report (5 lines max)

```text
internal discovery: <capability>
found:     <file:line> — <what it does>            (or: none)
reusable:  yes / partially / no
gaps:      <what is missing>
next:      reuse | adapt | external discovery
```

## Stop conditions

- A reusable implementation was found → stop; do not also search externally.
- Two broad searches found nothing → likely absent; move to external discovery
  rather than expanding the search pattern indefinitely.
- Do not read whole files to judge a helper; read its definition and one call
  site.

## Anti-patterns

- Building a utility before checking `utils/`, `shared/`, `core/`.
- Installing a dependency when an internal module covers 80% of the need.
- Reading a 3,000-line module to answer a question a symbol search answers.
