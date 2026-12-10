---
name: architecture-decision
description: Make and record a structural decision (dependency boundary, data model, protocol, cross-module pattern) as an ADR. Use when a choice affects multiple modules or is hard to reverse, when asked "should we...", when choosing a library or pattern, or when picking up work that depends on a prior architectural choice.
---

# Skill: Architecture Decision

Also read: `principles/build-vs-buy.md`, `principles/simplicity-and-complexity.md`,
`principles/quality-first.md`.

## Step 1 — Check whether it is already decided

Search `docs/decisions/ADR-*.md` for the topic before reasoning about it. A
re-decision that contradicts an existing ADR needs an explicit reason.

## Step 2 — Establish the constraint set

What must remain true (data compatibility, latency budget, deployment model,
license, team skills)? A decision without constraints cannot be evaluated, only
preferred.

## Step 3 — Enumerate real options (2–4)

For each: what it costs now, what it costs to maintain, what it makes hard later,
and how it fails. Include "do the smallest thing" as an option.

## Step 4 — Decide with a bias to simplicity

Prefer the option that adds the fewest new moving parts that satisfies the
constraints. Complexity needs a named, current requirement — not a hypothetical
future one.

## Step 5 — Record it

Write the ADR (`skills/write-adr` / `docs/decisions/ADR-TEMPLATE.md`) with:
context, options considered, decision, consequences (good and bad), and the
reversal cost.

## Step 6 — Verify the boundaries

Check the decision did not cross a module boundary it was meant to respect:

```bash
rg -n "from ['\"]\.\./\.\./" --glob '!**/node_modules/**' -m 5   # cross-package imports
```

If it did, either the ADR is wrong or the boundary is — resolve it explicitly.

## Anti-patterns

- Deciding by preference and backfilling constraints.
- An ADR that records only the winner and hides rejected options.
- Introducing a new layer for a problem that a function call solves.
