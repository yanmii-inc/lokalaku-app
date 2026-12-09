# Public repository — agent rules

This is the **public** Lokalaku repository. The hosted service code lives in
the separate private repository `lokalaku-services`. This repository must
stay independently clonable and buildable.

## Hard rules

1. **No private dependency.** Never add a submodule, a `file:` or path
   dependency, or a relative import that leaves this repository.
2. **No private source.** Never copy private backend code into `apps/` or
   `packages/` to make an import work. Use a documented HTTPS or WebSocket
   interface instead.
3. **No secrets.** No real keys, tokens, service-role keys, database URLs,
   project refs, or internal hostnames. Use `.env.example` placeholders.
4. **No deploy configuration.** Deployment, CI secrets, and hosting settings
   belong to the private repository.
5. **Tests ship with features.** A `feat` commit includes tests for its
   acceptance criteria.

## Layout

| Path | Owner |
|:---|:---|
| `apps/tenant-site/` | Astro tenant website template + widget island |
| `apps/owner-app/` | Flutter owner and staff app |
| `packages/` | Shared public packages (when created) |
| `docs/` | Public docs, ADRs, setup guides |

## Commands

```bash
cd apps/tenant-site && pnpm test && pnpm lint && pnpm build
cd apps/owner-app && flutter analyze && flutter test
```

## Commits

`<type>(<scope>): <subject>` with scope `web`, `mob`, `docs`, or `workspace`.
Maximum 72 characters. See `docs/architecture/commit-convention.md`.
