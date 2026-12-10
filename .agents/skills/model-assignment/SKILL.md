---
name: model-assignment
description: Assign each job to the least expensive reliable model profile or deterministic tool, from a verified registry. Use when a plan has jobs to route, when asked "which model should do this", when choosing a subagent model, or when deciding whether a job needs a stronger model at all.
---

# Skill: Model Assignment

Registry: `model-routing/registry/`. Policies:
`model-routing/policies/`. Adapters: `model-routing/adapters/`.

## Step 1 — Read the job contract

You need `type`, `requirements.capability_profile`, `requirements.tools`,
`modalities`, `min_context_window`, `risk_level`, `budget`, and `escalation`.

## Step 2 — Filter on hard requirements (drop, do not score)

Remove any candidate that cannot:

- call the required tools;
- produce the required modality or structured output;
- hold the required context;
- be accessed under the current policy (subscription vs. API vs. gateway vs.
  local).

A candidate that fails a hard requirement is not "a bit worse" — it is
ineligible. Record why it was dropped.

## Step 3 — Filter on reliability

Drop candidates whose measured results for this job category fall below the
minimum reliability in `model-routing/policies/task-capabilities.yaml`. If a
category has **no** measurement yet, treat the profile's designated default as
unverified and say so in the assignment record.

## Step 4 — Prefer deterministic tools

If the job is `tools_only` or its work is mechanical, route to a script, linter,
formatter, codemod, or package manager. Record the command, not a model.

## Step 5 — Choose the cheapest sufficient candidate

Estimate total cost = input + output + cached + tool overhead + expected retries.
Pick the lowest expected total cost that satisfies quality and latency limits.
Record the decision:

```yaml
assignment:
  job: <id>
  profile: <fast|balanced|reasoning|specialized|tools_only>
  candidate: <registry id or "tool:<command>">
  reason: <why it is sufficient>
  rejected: [{candidate: <id>, reason: <hard filter or below threshold>}]
  verified: <true|false>   # false when registry values are unverified
```

## Step 6 — Bound the escalation

Apply `model-routing/policies/escalation-policy.yaml`: attempt budget, objective
triggers, and the fallback profile. Escalate on evidence (failed checks,
malformed tool calls, schema failure, discovered complexity), never on
self-reported uncertainty alone.

## Step 7 — Record the outcome

After execution, record the observed result and cost in
`model-routing/evaluations/` — even a rough record beats none. Registry entries
without measurements are the main reason routing degrades over time.

## Never

- Invent a price, capability, or benchmark that was not verified. Use `null` and
  mark `last_verified`.
- Route a job to a model that lacks a required tool because "it is smarter".
- Silently substitute an unverified candidate when the requested one is
  unavailable — stop and ask.
