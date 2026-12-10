# Build vs. Buy vs. Reuse

## The rule

Choose the approach with the **lowest total lifecycle cost** that satisfies the
functional, operational, security, licensing, and maintenance requirements.
"Do we have budget to build it?" is not the question. "Is building it the
cheapest reliable way to own it?" is.

## Options to compare

| Option | When it wins | What it costs |
| :--- | :--- | :--- |
| Install a package | A compatible library exists | Dependency surface, upgrade treadmill |
| Reuse an internal module | The project already has the capability | Nothing new to own |
| Adopt / clone / fork a repo | A project is a suitable foundation | Fork maintenance, divergence |
| Integrate a service | A stable API already does it | Vendor cost, latency, ops, data residency |
| Adapt existing code | Close, but needs modification | Review burden, hidden coupling |
| Port across languages | Logic is reusable, dependency is not | Medium-to-high generation cost |
| Reimplement from a reference | Design is useful, code is not | High generation cost, no upstream fixes |
| Build from scratch | Nothing fits, or reuse costs more | Full ownership forever |

The order is a **preference**, not a rule. A service integration can carry more
operational cost than a small internal implementation; a port can be cheaper
than operating a second runtime.

## Cross-language candidates

The source language is a compatibility constraint, not a rejection. Evaluate in
this order:

1. Is there an equivalent package in the target language?
2. Can the existing implementation run as a service (HTTP/gRPC) instead of being
   ported?
3. Is there a language-neutral contract, schema, or specification to reuse?
4. Is a targeted port of one small, self-contained component cheaper than
   operating another runtime?
5. Is reference-based reimplementation actually necessary?

## Decision record

Write the decision down (see `templates/reuse-decision.md`): requirement, stack,
candidates, strategy per candidate, chosen strategy, rationale, and the
assumptions that would flip the decision. Undocumented buy/build choices get
re-litigated in every future session.

## Cost honesty

Direct implementation reuse saves **generation** cost. Reference-based
reimplementation saves none — you still generate the code, you only skip the
design work. Record which one you are doing; do not book them as the same
saving.
