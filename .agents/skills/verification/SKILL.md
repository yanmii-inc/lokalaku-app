---
name: verification
description: Run the checks a change requires, collect evidence, and report what passed, failed, or was skipped. Use before claiming any task complete, before committing, when asked to "verify", "test this", "check it works", or when a change touches auth, data, migrations, or performance.
---

# Skill: Verification

Policy: `verification/verification-policy.yaml`. Contract:
`policies/DEFINITION-OF-DONE.md`. Report template:
`templates/verification-report.md`.

## Step 1 — Classify the change

Map the change to a verification profile: `formatting`, `refactor`, `feature`,
`api`, `migration`, `security`, `architecture`, `performance`, `release`,
`docs`. If the change spans profiles, run the union of their required checks.

## Step 2 — Find the real commands

Read `docs/PROJECT-MAP.md` for per-area test/lint commands and package scripts.
Do not invent commands; if a command does not exist, that is a finding.

## Step 3 — Run the smallest sufficient set

Typically: formatter/lint on touched paths → type check → targeted tests →
relevant integration tests. Broad suites only when the change touches shared
surface or the policy requires it.

Preserve exit status when piping, e.g.:

```bash
set -o pipefail
pnpm vitest run src/auth 2>&1 | tail -40
```

An exit code hidden by a pipeline is not evidence.

## Step 4 — Verify behaviour, not just compilation

If the change is runtime behaviour, run it: the failing case before, the passing
case after. If you could not run it, say so — "it builds" is not "it works".

## Step 5 — Report evidence

```text
verification: <profile>
ran:     <command> → <result>            (one line per check)
skipped: <check> — <reason>
failed:  <check> → <first actionable error>
gaps:    <what this does not cover>
```

## Step 6 — Never weaken the gate

No deleted assertions, skipped tests, widened types, swallowed errors, or lint
suppressions to get green. Fix the cause. If the requested behaviour requires a
gate change, state it and verify what the gate protected.

## Step 7 — Feed the record

Add meaningful regressions or cost findings to `evaluations/IMPROVEMENT-LOG.md`
so the next session starts from evidence.
