---
name: context-optimization
description: Reduce context to the minimum needed for a job and move deterministic work out of the model. Use when a job is failing on context limits, when a session burns tokens re-reading the same files, when deciding between CLI/MCP/script, or when preparing a job's context pack.
---

# Skill: Context Optimization

Policy: `policies/CONTEXT-ROUTING.md`. Tools: `policies/TOOL-SELECTION-POLICY.md`.

## Step 1 — Measure before optimizing

Identify the current cost shape: which files/docs dominate the context, how many
times they were read, which tool outputs were large. Optimize the biggest item
first; guessing produces effort without effect.

## Step 2 — Replace sources with derived artifacts

| Instead of | Use |
| :--- | :--- |
| Whole repo | `node tools/scripts/repo-survey.mjs` or `graft map` |
| Whole file | Symbol skeleton / definition + one call site |
| Full log | `rg -m`, `--stat`, tail of relevant section |
| Whole doc set | The one ADR or section the decision needs |
| Re-reading a file each turn | The decision recorded in a note or ADR |

## Step 3 — Move deterministic work to tools

Search, formatting, linting, test running, dependency inspection, repetitive
rewrites: run them. Only interpretation and judgement stay with the model.

## Step 4 — Isolate exploration

Independent discovery that produces many dead ends runs in a subagent; the main
context gets the shortlist and rejection reasons only.

## Step 5 — Verify the effect

Compare before/after on the same task: context items, tokens if measurable,
turns to completion, and pass rate. If quality dropped, the optimization is
invalid — revert it.

## Step 6 — Record

Log the change in `evaluations/IMPROVEMENT-LOG.md` with the measurement method.
An unmeasured optimization claim is a hypothesis, not an improvement.

## Anti-patterns

- Building a context-pack generator before the need recurs.
- Trimming context by deleting the acceptance criteria or the failing test.
- Enabling every MCP server "in case".
- Re-reading files that a summary already answers.
