# Quality First

## The rule

**A task is not done because an agent says it is done.** Done means relevant
checks ran and their evidence is reported.

Efficiency policies never bypass permission controls, secret handling, license
review, security checks, data protection, or required human approval. If a
cheaper path requires disabling a gate, the answer is no.

## Evidence standard

A completed change reports:

- what changed;
- which checks ran, and their result;
- which checks were skipped, and why;
- known risks and follow-up work;
- the commit, diff, or artifact that carries it.

"Tests should pass" is not evidence. "`pnpm test --filter api` → 42 passed" is.

## Proportional verification

Match checks to change type and risk (`verification/verification-policy.yaml`).
A typo does not need an integration suite; an auth change does not ship on lint
alone. Over-verifying is a cost defect; under-verifying is a quality defect.

## Never weaken a gate to get green

Do not delete assertions, skip tests, widen types to `any`, swallow exceptions,
or add lint suppressions to make a check pass. Fix the cause. If the requested
behaviour genuinely requires a check change, say so explicitly and verify the
behaviour it was protecting.

## Failure reporting

Report failed and unrun checks as failures and gaps. A silent skip is worse than
a red build because it corrupts the record that future decisions rely on.
