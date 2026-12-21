# ADR-001: owned Rust backend

**Status:** Accepted · **Supersedes:** the former managed-backend proposal

Lokalaku uses the Rust backend and PostgreSQL migrations in the private
services repository as its single application backend. The Rust HTTP API owns
authentication, sessions, tenant CRUD, visitor writes, feed persistence, and
publish orchestration. Its WebSocket contract owns realtime topics.

The owner app, tenant site, admin app, and build worker use narrow HTTP
contracts. No client initializes a backend vendor SDK or connects directly to
PostgreSQL. The worker owns filesystem-bound Astro builds and media processing;
publication uses an atomic `current` symlink so a failed build cannot replace
the last good output.
