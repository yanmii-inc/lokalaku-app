# Verification Report — <change>

> Skill: `skills/verification`. Policy: `verification/verification-policy.yaml`.
> Fill in commands **as run**, with their real results.

## Change

- **Profile**: `<formatting | refactor | feature | api | migration | security | architecture | performance | release | docs>`
- **Risk**: `<low | medium | high>`
- **Files changed**: `<paths>`
- **Artifact**: `<commit sha / diff / branch>`

## Checks

| Check | Command | Result | Notes |
| :--- | :--- | :--- | :--- |
| Formatter | `<cmd>` | pass / fail / skipped | |
| Lint | `<cmd>` | | |
| Type check | `<cmd>` | | |
| Unit tests | `<cmd>` | | `<n> passed, <n> failed` |
| Integration tests | `<cmd>` | | |
| Build | `<cmd>` | | |
| Security scan | `<cmd>` | | |
| Measurement | `<cmd>` | | `<before → after>` |

## Skipped

| Check | Reason |
| :--- | :--- |
| `<check>` | `<why it does not apply or could not run>` |

## Behaviour verification

- Reproduced before: `<command / observation>`
- Verified after: `<command / observation>`
- Not verified (and why): `<…>`

## Gaps and risks

- `<what this verification does not cover>`
- `<follow-up work>`

## Handoff

- What changed: `<…>`
- What is verified: `<…>`
- What is not: `<…>`
- Next step: `<…>`
