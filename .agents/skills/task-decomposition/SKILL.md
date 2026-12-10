---
name: task-decomposition
description: Break a request into jobs with objectives, inputs, dependencies, capability profiles, and verification criteria. Use when a request spans more than one concern, is estimated at more than one sitting of work, when asked to "plan", "break down", or "scope" a task, or before model assignment.
---

# Skill: Task Decomposition

Taxonomy: `policies/TASK-TAXONOMY.yaml`. Contract: `policies/JOB-CONTRACT.schema.json`.
Template: `templates/implementation-plan.md`.

## Step 1 — Restate the outcome

One sentence: what is true when the whole request is done, stated as an
observable fact. If acceptance criteria are missing and cannot be inferred, this
is an `intake` job — stop and ask.

## Step 2 — Split along verification boundaries

A job boundary is justified when the two halves can be **verified separately**.
Do not split by file, layer, or symmetry; split by independently checkable
outcome.

```text
Good: "migration applied and reversible" | "endpoint returns filtered list"
Bad:  "write the models" | "write the handlers"
```

## Step 3 — Classify each job

Use one `type` from the taxonomy. Apply its `classification_rules` (security
dominates; unverifiable request is intake; "faster" without a baseline is
measurement; mechanical work is `formatting`).

## Step 4 — Emit contracts

For each job, emit a contract validating against
`policies/JOB-CONTRACT.schema.json`:

- `id`, `type`, `objective`;
- `inputs` — the only context allowed in (paths/symbols/docs);
- `dependencies` — job ids that must finish first;
- `parallelizable` — true only when write surfaces do not overlap;
- `requirements.capability_profile` — `fast | balanced | reasoning | specialized | tools_only`;
- `requirements.tools` — capabilities the candidate must support;
- `requirements.risk_level`;
- `output` and `verification` — from the type's verification profile;
- `escalation` — bounded (`after_failed_attempts`, `fallback_profile`).

## Step 5 — Order and prune

1. Topologically order by `dependencies`; mark the parallel frontier.
2. Delete jobs that produce nothing verifiable — that is usually a sign of
   over-decomposition.
3. If the plan has more than ~7 jobs for a single request, ask whether the
   request should be split into separate sessions.

## Step 6 — Hand off

Proceed to `model-assignment` with the contract list. Do not start execution
until every job has a capability profile and a verification criterion.

## Anti-patterns

- A job whose completion cannot be checked.
- Assigning a model before the job contract exists.
- Splitting by layer instead of by verifiable outcome.
- One mega-job for a multi-concern request.
