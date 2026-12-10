# Context Routing Policy

> The repository's `AGENTS.md` already defines Tier 0–5 reading rules. This
> document does not repeat them: it defines **what kind of information is allowed
> into a job's context** and **when**. Read the tier, then apply the class rules.

## 1. Context classes

| Class | Lifetime | Content | Budget |
| :--- | :--- | :--- | :--- |
| **Always-on** | Every request | Short, stable, high-value rules (global principles, commit rules, task lifecycle) | < 200 lines total |
| **On-demand skill** | Loaded when triggered | Procedures (`skills/*/SKILL.md`) | One skill at a time |
| **Project reference** | Loaded selectively | Architecture, project map, ADRs, glossary, milestones | Only the entry the task needs |
| **Job context** | One job | Files, symbols, logs, docs, decisions relevant to that job | Listed in the job contract's `inputs` |
| **Isolated context** | One subagent | Independent discovery or analysis | Never returned wholesale; return the finding |

## 2. Rules

1. **The job contract's `inputs` is the allow-list.** If a file is not listed,
   it does not belong in the job's context unless a decision-critical question
   forces it — and then it gets added to `inputs` with a reason.
2. **Always-on stays short.** A rule that needs three paragraphs belongs in a
   policy file and is loaded on demand. Duplicated rules drift; link instead.
3. **Prefer derived artifacts over raw sources.** A project map, symbol skeleton,
   or ADR summary costs a fraction of the files it describes. Use
   `graft ask` / `graft skeleton` / `tools/scripts/repo-survey.mjs` before
   reading source.
4. **Isolate pollution.** Discovery that produces many dead ends runs in a
   subagent; the main context receives only the shortlist and the rejection
   reasons.
5. **No whole-repository dumps.** Ever. Progressive inspection:
   metadata → README → docs → targeted source.
6. **Provenance.** Every context pack records where each item came from (path,
   commit, or URL) so the same pack can be reproduced.
7. **Budget before size.** If a job needs more context than its profile's safe
   range, split the job — do not widen the context.

## 3. Context pack manifest

When a context pack is generated (manually or by a script), record:

```yaml
context_pack:
  job: <job id>
  created: <ISO date>
  items:
    - path: src/auth/session.ts
      reason: token refresh logic under change
      lines: 40-120
  excluded:
    - path: docs/**
      reason: not relevant to this job
  total_estimate_tokens: <number or null>
```

## 4. Trigger map (skill → context it may load)

| Skill | May load |
| :--- | :--- |
| `internal-capability-discovery` | Project map, manifests, surveys, symbol skeletons |
| `repository-discovery` | README and docs of external candidates (never cloned source first) |
| `reuse-assessment` | Shortlist summaries, license and maintenance signals |
| `task-decomposition` | Task brief, taxonomy, verification policy |
| `model-assignment` | Job contract, registry, routing policy |
| `context-optimization` | Context pack manifest, job history |
| `architecture-decision` | ADR index, project map, relevant module boundaries |
| `verification` | Verification policy, changed-file list, project map test commands |

## 5. Build a context builder only when it pays

Do not build tooling to assemble context until repeated tasks show manual
gathering is wasteful. When that happens, the builder must support: explicit
include/exclude, provenance, size limits, and a reproducible manifest. It must
never perform an indiscriminate crawl.
