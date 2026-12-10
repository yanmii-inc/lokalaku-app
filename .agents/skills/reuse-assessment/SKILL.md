---
name: reuse-assessment
description: Decide between installing a package, reusing an internal module, adopting a repository, integrating a service, adapting code, porting across languages, reimplementing from a reference, or building from scratch. Use after discovery, when choosing a dependency or architecture approach, when asked "should we use X or build it", or when a cross-language candidate appears.
---

# Skill: Reuse Assessment

Principles: `principles/software-reuse.md`, `principles/build-vs-buy.md`.
Output template: `templates/reuse-decision.md`.
Taxonomy levels (1–8): `principles/software-reuse.md`.

## Step 1 — Fix the requirement

State the capability, hard constraints, and acceptance criterion. If the
requirement is vague, go back to intake — an assessment of a vague requirement
is a guess.

## Step 2 — List candidates with their reuse level

For each option, record: type, stack, reuse level (1–8), and whether the reuse is
**direct** (real code runs) or **indirect** (re-derived from a reference).

Include the option "reuse internal module" whenever internal discovery found
something, and "build from scratch" as the honest baseline.

## Step 3 — Compare on total lifecycle cost

Price in: implementation effort, integration effort, operational surface,
upgrade/maintenance burden, license obligations, security exposure, and
lock-in. A service integration is not free because the code is not yours.

Cross-language candidates — evaluate in this order:

1. equivalent package in the target language;
2. run the existing implementation as a service (HTTP/gRPC);
3. reuse a language-neutral contract (schema, spec, protocol);
4. targeted port of a small self-contained component;
5. reference-based reimplementation.

The source language is a constraint, not a rejection.

## Step 4 — Decide and justify

```yaml
requirement: <capability>
stack: <target>
candidates:
  - {type: package, stack: <lang>, strategy: install_dependency, direct_reuse: true, status: preferred}
  - {type: reference, stack: <lang>, strategy: reimplement, direct_reuse: false, status: fallback}
decision:
  strategy: <chosen>
  rationale: <one or two lines>
  assumptions: [<what would flip this decision>]
```

## Step 5 — Check before committing to the choice

- Does the chosen option satisfy every hard constraint (license, runtime, size)?
- Is the failure mode acceptable (what happens when the upstream project dies)?
- Is the cheaper option only cheaper because it defers work (porting cost paid
  later at higher rate)?

## Anti-patterns

- Booking reference-based reimplementation as if it saved generation cost.
- Choosing a service for a 20-line problem.
- Choosing a fork for a one-line patch.
- Choosing "build" without naming what was rejected and why.
