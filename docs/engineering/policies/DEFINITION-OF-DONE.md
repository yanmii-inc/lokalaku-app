# Definition of Done

> A job is done when its verification profile's checks have run and their results
> are reported. Agent confidence is not evidence.
> Profiles are defined in `verification/verification-policy.yaml`; this file
> states the contract in human terms.

## 1. Universal DoD (every job)

- [ ] Objective in the job contract is satisfied by the change, not by a claim.
- [ ] The smallest viable change was made; no unrelated files touched.
- [ ] Relevant checks ran and their outcome is reported verbatim.
- [ ] Skipped checks are listed with a reason.
- [ ] Known risks and follow-up work are stated.
- [ ] The artifact (commit, diff, file) carrying the change is identified.

## 2. DoD by change type

| Change type | Required evidence |
| :--- | :--- |
| Formatting / mechanical | Formatter or lint passes; diff contains only mechanical changes |
| Refactor | Formatter, lint, targeted tests pass; no behaviour change claimed without tests |
| Feature | Type check, unit tests, relevant integration tests; acceptance criteria mapped to checks |
| Fix | Reproduction signal before, passing check after |
| API change | Contract/compatibility check, API docs updated |
| Migration | Migration applies, schema consistent, rollback path documented |
| Security-sensitive | Permission review, security/static scan, targeted tests |
| Architecture | ADR written, dependency boundaries checked, regression risks listed |
| Performance | Before/after measurement with the same method and inputs |
| Release | Build artifact, environment config, smoke test, rollback plan |
| Docs only | Links resolve, claims match code, no stale references introduced |

## 3. Prohibited shortcuts

Any of these turns a "done" into "not done":

- deleting or weakening assertions, or skipping tests, to get green;
- widening types, adding suppressions, or swallowing errors to silence a check;
- claiming a check passed when it was not run;
- claiming a behaviour works when only a build was run;
- reporting an estimate as a measurement.

If a requested behaviour requires a gate change, state it explicitly, justify it,
and verify the behaviour the gate was protecting.

## 4. Traceability

Every behavioural change (`feat`, `fix`, `perf`) traces to a requirement, task,
ADR, or issue, enforced here by the commit-footers check. Documentation of the
decision lives where the next session will look: ADR, task file, milestone.

## 5. Handoff

The delivery record answers, in order: what changed, what was verified, what was
not, what is risky, what is next. If a reviewer cannot verify the claim from the
record alone, the record is incomplete.
