# Reuse Decision — <requirement>

> Recorded so the choice is not re-litigated every session.
> Skill: `skills/reuse-assessment`. Taxonomy: `principles/software-reuse.md`.

## Requirement

- **Capability**: `<what must be true>`
- **Target stack**: `<language / runtime / framework>`
- **Hard constraints**: `<license, size, offline, self-hosted, latency, budget>`
- **Acceptance criterion**: `<how completion is checked>`

## Candidates

| # | Type | Stack | Level (1–8) | Strategy | Direct reuse | Status |
| :-: | :--- | :--- | :--- | :--- | :---: | :--- |
| 1 | package | `<lang>` | 1 | install dependency | yes | preferred |
| 2 | internal module | `<path>` | 2 | reuse | yes | alternative |
| 3 | service | `<lang>` | 4 | integrate | yes | alternative |
| 4 | reference | `<lang>` | 7 | reimplement | no | fallback |
| 5 | — | `<lang>` | 8 | build from scratch | no | fallback |

## Cost comparison

| Candidate | Build effort | Integration effort | Ops burden | Maintenance | Lock-in |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | low | low | none | upstream | low |
| … | … | … | … | … | … |

> Estimate honestly. Reference-based reimplementation does **not** save
> generation cost; it moves design cost into generation cost.

## Decision

```yaml
decision:
  strategy: <install_dependency | reuse_internal | adopt | fork | integrate | adapt | port | reimplement | build>
  rationale: <why this is the lowest total lifecycle cost that meets the constraints>
  assumptions:
    - <assumption that would flip the decision>
  rejected:
    - {candidate: <#>, reason: <hard constraint or cost>}
```

## Follow-ups

- [ ] `<license/permission check if needed>`
- [ ] `<version pinning or upgrade policy>`
- [ ] `<ADR if the decision is structural>`
