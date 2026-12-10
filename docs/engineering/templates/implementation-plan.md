# Implementation Plan — <request>

> Skill: `skills/task-decomposition`. Contracts validate against
> `policies/JOB-CONTRACT.schema.json`. Job types come from
> `policies/TASK-TAXONOMY.yaml`.

## Outcome

One sentence, stated as an observable fact: `<what is true when this is done>`

## Constraints

- Baseline check: `<command that proves the current state>`
- Acceptance: `<checks that prove the outcome>`
- Out of scope: `<explicitly not doing>`

## Discovery findings

| Question | Answer | Source |
| :--- | :--- | :--- |
| Does the project already have this? | `<yes/no/partial>` | `<file:line>` |
| Does the ecosystem have this? | `<candidate or none>` | `<url>` |
| Reuse decision | `<strategy>` | `templates/reuse-decision.md` |

## Jobs

### Job 1 — `<id>`

```yaml
job:
  id: <slug>
  type: <job type>
  objective: <one sentence>
  inputs: [<path>, <symbol>, <doc>]
  dependencies: []
  parallelizable: false
  requirements:
    capability_profile: balanced
    tools: [repository-read, file-edit, test-runner]
    risk_level: low
  output:
    artifacts: [code_changes, implementation_summary]
  verification: [typecheck, targeted_tests]
  escalation:
    after_failed_attempts: 2
    fallback_profile: reasoning
```

### Job 2 — `<id>`

```yaml
job:
  id: <slug>
  type: <job type>
  objective: <one sentence>
  inputs: []
  dependencies: [<job 1 id>]
  requirements:
    capability_profile: fast
    risk_level: low
```

## Order

1. `<job id>` → `<job id>` (sequential: shares write surface)
2. `<job id>` ∥ `<job id>` (parallel: independent)

## Assignment record

| Job | Profile | Candidate / tool | Reason | Verified |
| :--- | :--- | :--- | :--- | :--- |
| `<id>` | balanced | `<registry id>` | `<why sufficient>` | `<true/false>` |

## Risks

| Risk | Mitigation |
| :--- | :--- |
| `<risk>` | `<mitigation>` |
