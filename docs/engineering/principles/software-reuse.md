# Software Reuse

## The rule

Reuse at the **highest level that fits**. Reuse is not synonymous with copying
code.

## Reuse taxonomy

| Level | Strategy | Generation burden | Typical case |
| :---: | :--- | :--- | :--- |
| 1 | Install a package | Very low | Compatible library solves it |
| 2 | Reuse an internal module | Very low | Capability already in the project |
| 3 | Adopt / clone / fork a repo | Low–medium | A project is a suitable base |
| 4 | Integrate a service | Low–medium + operations | A stable API provides it |
| 5 | Adapt existing implementation | Medium | Existing code can be modified |
| 6 | Port across languages | Medium–high | Logic reusable, dependency not |
| 7 | Reimplement from a reference | High | Design useful, code not |
| 8 | Build from scratch | High | Nothing fits |

## Direct vs. indirect reuse

- **Direct** — the implementation itself runs in your project (levels 1–2), or
  is integrated/adapted from real code (levels 3–6).
- **Indirect** — you re-derive an implementation from documentation, a spec, or
  a reference implementation (level 7).

Direct reuse removes output-token cost. Indirect reuse moves cost from design to
generation; it does not remove it. Never report them as equivalent savings.

## Reuse is more than dependencies

Protocols, schemas, specifications, and documented patterns are legitimate
reuse. Adopting an OpenAPI schema, a JSON Schema, or a well-documented state
machine can eliminate a design phase without importing a runtime.

## Compatibility gates

Before adopting anything, check: license, runtime/version compatibility,
security posture, maintenance activity, transitive dependency weight, and
whether the capability is a load-bearing part of the project. A dependency is a
permanent maintenance and upgrade obligation, not a one-time gift.

## Failure modes

- Importing a large dependency for one small function.
- Forking when a wrapped dependency would do.
- Copying code without its license obligations.
- Treating a reference implementation as if it cost nothing to re-derive.
- Reusing a service and ignoring the operational surface it adds.
