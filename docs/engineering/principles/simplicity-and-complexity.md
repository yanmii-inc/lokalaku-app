# Simplicity and Complexity

## The rule

**Add complexity only when a repeated use case or a benchmark demonstrates its
value.** Complexity is a loan; interest is paid every session.

## What counts as complexity

- A new runtime, process, queue, or deployment unit.
- A new abstraction, layer, or indirection.
- A new configuration surface or policy file.
- A new agent, subagent, skill, tool, or MCP server.
- A new build step.

Each one costs: more context to load, more places to drift, more failure modes.

## Tests for a proposed addition

1. **Repetition** — has this situation occurred more than twice?
2. **Measurable benefit** — can you state the gain (tokens, latency, defects,
   rework) and how you would observe it?
3. **Existing alternative** — does a native runtime feature, existing script, or
   current convention already cover it?
4. **Removal cost** — if it turns out wrong, how much must be deleted?

If (1) and (2) are not both satisfied, do not add it.

## The reverse rule

When a layer no longer earns its cost — the tool is unused, the policy is never
consulted, the abstraction has one implementation — delete it. Simplicity is
maintained by subtraction, not only by restraint.

## What simplicity is not

- Not fewer files. One giant file is not simpler than a clear module boundary.
- Not less documentation. Undocumented decisions move cost into every future
  session.
- Not skipping verification. Cheaper now, expensive on regression.

## Target of the first release

The system should be the **smallest layer that makes decisions repeatable**:
principles, policies, job contracts, a handful of skills, and evidence. Nothing
else until a benchmark says it is needed.
