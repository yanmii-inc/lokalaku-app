# Commit convention

```
<type>(<scope>): <subject>
```

- Types: `feat` `fix` `docs` `refactor` `test` `chore` `perf` `ci` `revert`
  `style`.
- Scopes: `web` (`apps/tenant-site`), `mob` (`apps/owner-app`), `docs`,
  `workspace` (root tooling).
- Subject: imperative, maximum 72 characters, no trailing period.
- Body lines wrap at 72 characters.

Footers: `Closes: #NNN` · `Refs: #NNN` · `See: ADR-NNN` ·
`Implements: REQ-XX-NNN`.

`feat`, `fix`, and `perf` commits need at least one traceability footer.
Other types are exempt.

Examples:

```
feat(web): add callback status to widget island
docs(docs): explain the open-core boundary
chore(workspace): add pnpm lockfile for tenant site
```
