# Operating Model

> How the layers of this system interact, what runs when, and where the boundary
> between "configure the runtime" and "build the missing layer" sits.
> This is the document installed into target projects as
> `docs/engineering/OPERATING-MODEL.md`.

## 1. Layers

| Layer | Responsibility | Location | Form |
| :--- | :--- | :--- | :--- |
| Principles | Why decisions are made this way | `principles/` | Markdown |
| Policies | Rules for reuse, routing, context, tools, verification | `policies/`, `model-routing/policies/`, `verification/` | YAML / Markdown |
| Skills | On-demand procedures | `skills/*/SKILL.md` | Markdown with frontmatter |
| Adapters | Runtime-specific mapping | `model-routing/adapters/` | Markdown |
| Registry | Which candidates exist and what they cost | `model-routing/registry/` | YAML |
| Tools | Deterministic execution | `tools/`, project CLIs | Scripts / catalog |
| Evaluation | Evidence of effect | `evaluations/`, `model-routing/evaluations/` | Records |

Installed into a target project as: `docs/engineering/{principles,policies,templates,verification}`,
`docs/engineering/OPERATING-MODEL.md`, `.agents/skills/<name>/SKILL.md`, and
`.claude/skills/<name>.md`. The kit root remains the single source of truth.

## 2. Lifecycle

```text
request
  → intake            (task brief: outcome + acceptance)
  → internal discovery (does this project already do it?)
  → external discovery (does the ecosystem?)
  → reuse assessment   (lowest total-cost strategy)
  → decomposition      (jobs with contracts)
  → assignment         (least expensive reliable candidate or tool)
  → context prep       (declared inputs only)
  → execution          (smallest viable change)
  → verification       (profile-driven checks, evidence)
  → delivery           (report: changed / verified / not / risks)
  → measurement        (assignment + result records)
```

### Skip conditions

| Stage | Skip when |
| :--- | :--- |
| internal discovery | The change is inside a file whose content is already known (Tier 0 work) |
| external discovery | The capability is internal or the change is project-specific |
| reuse assessment | Nothing was discovered, or the only option is an obvious existing module |
| decomposition | The request is a single verifiable change |
| assignment | The job is deterministic (`tools_only`) |
| context prep | The job's inputs are already two or three known files |
| measurement | Trivial work with no routing decision |

**Never skipped:** verification appropriate to the change, and delivery reporting
of what was not verified.

## 3. Decision boundaries

- **Reuse the runtime.** Skills loading, hooks, permissions, subagents, MCP: if
  the runtime provides it, configure it. Do not rebuild it.
- **Build the decision layer.** Taxonomy, contracts, routing, context rules,
  verification profiles, measurement — the runtime does not provide these.
- **Isolate adapters.** Only adapter files may name a runtime field, flag, or
  vendor model id. Canonical content must stay portable.
- **Keep always-on small.** `AGENTS.md` holds short rules and links. Detail lives
  in policies loaded on demand.

## 4. Model assignment in one screen

1. Each job declares a capability profile: `fast`, `balanced`, `reasoning`,
   `specialized`, or `tools_only`.
2. The router hard-filters candidates by tools, modality, context, access method.
3. It drops candidates below the measured reliability threshold for the category.
4. It picks the lowest expected total cost that meets quality and latency.
5. It records the choice, the rejected candidates, and whether the numbers were
   verified.
6. Escalation is bounded and evidence-based (`model-routing/policies/escalation-policy.yaml`).

## 5. Verification in one screen

- Change type selects a profile (`verification/verification-policy.yaml`).
- Risk level raises it, never lowers it.
- Evidence is reported in the verification report template.
- Skipped checks are reported with reasons.
- Gates are never weakened to pass.

## 6. Portability

The canonical layer must work unchanged with a different agent runtime. Anything
that cannot is adapter content:

| Portable | Adapter-only |
| :--- | :--- |
| Principles, policies, taxonomy, contracts | Runtime field names, config paths |
| Skill procedures (trigger + steps) | Skill packaging format, model aliases |
| Verification profiles | Hook syntax, CI wiring |
| Routing rules | Provider ids, access methods, prices |

## 7. Adding complexity

A new skill, policy file, tool, or adapter requires: a repeated use case, an
observable benefit, and no existing mechanism that already covers it. Otherwise
it is not added. Remove what stops being used.
