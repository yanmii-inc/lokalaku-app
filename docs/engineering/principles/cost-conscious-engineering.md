# Cost-Conscious Engineering

## The rule

Optimize **cost per verified outcome**, not token count per prompt.

Tokens are one cost among many: output generation, cached input, tool and API
charges, latency, retries, rework, and human intervention.

## Where the cost actually goes

| Driver | Usual cause | Lever |
| :--- | :--- | :--- |
| Output tokens | Generating code that already exists | Reuse-first discovery |
| Input tokens | Whole-repository dumps, always-on rules | Context routing, progressive inspection |
| Retries / rework | Wrong model for the job, vague contract | Job contracts, capability profiles |
| Tool overhead | Too many enabled MCP servers and tool descriptions | Tool selection policy |
| Human time | Ambiguous acceptance criteria | Intake, Definition of Done |

## Rules

1. **Research before generating.** Input is cheaper than output on most model
   and provider combinations, and discovering an existing solution removes the
   output entirely.
2. **Deterministic tools before models.** Search, formatting, linting, tests,
   dependency inspection, and mechanical rewriting do not need inference.
3. **Minimum sufficient model.** The cheapest model that reliably meets the
   job's capability requirement — not the strongest one by reflex.
4. **Minimum sufficient context.** Targeted files, symbols, docs, and decisions
   only.
5. **Bounded retries.** Escalation has a limit and a budget; past it, ask a
   human.
6. **Measure, do not assume.** Record actual usage where available; label every
   estimate as an estimate.

## Honesty rules for reporting savings

- Compare equivalent outcomes. If quality or scope moved, the comparison is
  invalid.
- Never claim a saving from reference-based reimplementation as if it were
  direct reuse.
- Keep token counts and money separate; do not merge unlike units into one
  number without stating the assumptions.
- A cheaper workflow that increases regressions is more expensive.
