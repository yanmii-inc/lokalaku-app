# Repository & Capability Discovery

> Principle. Detail lives in `skills/internal-capability-discovery` and
> `skills/repository-discovery`. Do not restate these rules in always-on files.

## The rule

**Search before synthesizing, and check inside before looking outside.**

Before generating an implementation, establish whether the capability already
exists — first in the current repository, then in the wider ecosystem.

## Order of investigation

1. **Internal** — dependency manifests, module boundaries, existing services,
   project map, targeted symbols. Stop as soon as the capability is found.
2. **External** — packages, repositories, services, specifications, docs.
3. **Source code** — only to answer a decision-critical question.

## Progressive inspection (external)

A competent engineer does not clone a repository to decide whether it is
relevant. Follow the same path for every candidate:

1. Repository metadata and description.
2. README and quick-start.
3. Official docs: features, API reference, examples, demo.
4. License, release cadence, maintenance signals, compatibility, limitations.
5. Map the documented capability onto the acceptance criteria.
6. Inspect source only for the remaining feasibility question.
7. Clone or install only after the candidate clears the relevance threshold.

## Stop conditions

- One candidate clearly meets the requirement with acceptable risk → decide.
- A candidate fails license, compatibility, maturity, or a hard capability
  check → reject it and move on; do not write a long analysis for a candidate
  that fails a basic check.
- The decision is already sufficiently supported → stop researching. Extra
  reading is cost without value.

## Anti-patterns

- Reading the whole repository to decide if one function exists.
- Searching by framework name when the requirement is a capability.
- Continuing discovery after the evidence already forces a decision.
- Treating "I found a blog post" as discovery; find the implementation,
  specification, or service.

## Evidence

Every discovery step should leave a one-line trace: what was checked, what was
found, what was ruled out. That trace is what the reuse decision is built from.
