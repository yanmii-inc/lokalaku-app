# Tool Selection Policy

> Applies to any job that needs information or an action. Rule of thumb:
> **if a deterministic tool can do it, a model must not.**
> Capability inventory: `tools/TOOL-CATALOG.yaml`. Context rules: `policies/CONTEXT-ROUTING.md`.

## 1. Selection table

| Work | First choice | Use a model only when |
| :--- | :--- | :--- |
| Local file / symbol search | `rg`, `fd`, IDE index, AST tools | Results need interpretation |
| Git state and history | `git` CLI (`status`, `diff`, `log`, `blame`) | Change intent or trade-offs need reasoning |
| Dependency metadata | Package manager CLI (`npm ls`, `pnpm why`, `go list`) | A compatibility decision needs reasoning |
| Formatting and lint | Native formatter/linter | The fix needs non-trivial judgement |
| Tests and coverage | Test runner | A failure needs diagnosis |
| Documentation lookup | Official docs, docs tooling, relevant MCP | Docs must be compared or summarised |
| External system actions | Supported API / MCP | The action needs planning |
| Repetitive deterministic transformation | Script or codemod | Rules are ambiguous or unstable |
| Project-wide orientation | `tools/scripts/repo-survey.mjs`, project map | Orientation is insufficient for the decision |

## 2. MCP is not automatically better than CLI

Enable an MCP server when it provides access or workflow capabilities that a
CLI/API path cannot provide as cheaply. Every enabled server adds tool
descriptions to every request, so:

- enable only servers used in the current workflow;
- prefer a server whose tools are narrow and whose output is compact;
- disable or remove a server whose capability is covered by an existing CLI.

## 3. Tool surface budget

Keep the enabled surface legible: if you cannot say which job uses a tool, it
should not be enabled. Tool descriptions, lists, and verbose outputs are input
tokens paid on every turn.

## 4. Output discipline

- Prefer commands with bounded output: `rg -m`, `git log -n`, `--stat`,
  `head`, a specific line range.
- Never dump a whole file or whole log when a window answers the question.
- When a tool output is truncated, narrow the query rather than re-running the
  same broad command.

## 5. Escalation from tool to model

Escalate to inference when: the tool's output is ambiguous, the decision needs
trade-offs, the transformation rule is unstable, or the tool cannot express the
operation. Record which tool was tried — that record is what prevents the same
dead end next session.

## 6. Safety

- Never put credentials in a command that is logged, in a prompt, or in a repo
  file.
- Do not run destructive git or filesystem commands without explicit user
  authorization.
- Prefer read-only inspection before any mutation.

## 7. Adding a tool

A tool earns its place when (a) the need has recurred, (b) its benefit is
observable (fewer tokens, fewer failures, or a capability otherwise absent), and
(c) no existing tool covers it. Record it in `tools/TOOL-CATALOG.yaml` with a
`use_when` line. Remove tools that stop being used.
