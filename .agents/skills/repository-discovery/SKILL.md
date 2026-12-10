---
name: repository-discovery
description: Progressively evaluate external packages, repositories, services, and specifications without cloning or reading their source first. Produces a short candidate report. Use when a capability must come from outside the project, when asked "is there a library/service for X", "find a package that does Y", or before building something that likely exists upstream.
---

# Skill: Repository / Package Discovery

Principle: `principles/repository-discovery.md`. Template:
`templates/repository-evaluation.md`.

## Step 1 — Write the requirement before searching

One short block: capability needed, stack and runtime, hard constraints (license,
self-hostable, size, offline), and the acceptance criterion. A search without
this becomes browsing.

## Step 2 — Search by capability

Use several phrasings: the capability name, the problem statement, and the
domain term. Search package registries and code hosts, not just the web.
Constraints belong in the query (`language:go`, `license:mit`, keywords).

## Step 3 — Screen on metadata only (cheap rejection)

For each hit, from the listing/metadata alone:

- last release and last commit (maintained?);
- license (usable?);
- stars/usage are a weak signal — treat as noise unless extreme;
- description match with the requirement.

Reject on any hard constraint here. Do not open the repo.

## Step 4 — Read docs before source

Shortlist ≤ 3. For each: README → quick start → official docs / API reference →
changelog → license. Extract the capability match, installation path, and known
limitations.

**Only now**, if a specific feasibility question remains (e.g. "does it expose
the callback I need?"), inspect the narrowest relevant source file. Never clone
before this point.

## Step 5 — Report

For each shortlisted candidate, fill `templates/repository-evaluation.md`
(inline is fine, ≤ 15 lines each):

```text
candidate: <name> <url>
type:      package | repository | service | specification | reference
match:     <what it does that satisfies the requirement>
stack:     <language/runtime>  license: <license>  maintained: <last release>
gaps:      <unknowns / missing pieces>
strategy:  install | adopt | fork | integrate | adapt | port | reference | reject
reason:    <one line>
```

## Step 6 — Hand off

If one candidate clearly satisfies the requirement with acceptable risk: stop and
hand to `reuse-assessment`. If all candidates fail: say so explicitly and
recommend build-from-scratch with the evidence.

## Stop conditions

- A candidate passes all hard checks and the docs answer the feasibility
  questions → stop researching.
- A candidate fails license, compatibility, or maturity → reject in one line,
  do not write an essay about it.
- Three candidates evaluated and none fit → recommend build; more searching is
  usually cheaper to do later than now.

## Anti-patterns

- `git clone` as the first move.
- Judging a library by star count.
- Reading `src/` of a candidate whose license already disqualifies it.
- Reporting a candidate without its license and maintenance date.
