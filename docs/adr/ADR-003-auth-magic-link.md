# ADR-003: Owner auth via owned Rust backend Auth email magic link

**Status:** Accepted · **Consolidates:** `docs/decisions.md` D-4

## Context

PRD §6.1 requires owner auth without paid SMS. Options: email magic link, Google Sign-In, phone OTP.

## Decision

Use **owned Rust backend Auth email magic link**. `owned Rust HTTP client` handles session persistence, token refresh, and secure storage — no custom auth endpoints to build or secure.

## Consequences

- **Positive:** free (no SMS vendor), built-in, MFA available later.
- **Negative:** owners must have an email address; open-rate of magic-link emails on Indonesian SME email accounts should be observed in pilots. Google Sign-In can be added later as a second provider without rework; phone OTP stays out until a paid SMS provider is accepted.
