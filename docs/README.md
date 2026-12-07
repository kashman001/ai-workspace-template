<!--
File: docs/README.md
Purpose: Index of workspace documentation — which doc answers which need.
-->

# Workspace Docs — Index

One row per need. Open only the doc you need (see `docs/zoom-model.md` for
why loading less is the point).

## Using the workspace

| I want to… | Read |
|---|---|
| Find status, decisions, or how to contribute — without being an engineer | [`for-non-engineers.md`](for-non-engineers.md) (entry point + glossary); status index: [`work/README.md`](../work/README.md) |
| Instantiate the template for my project | [`template-usage.md`](template-usage.md) (markdown) or the rendered [`setup-guide.html`](setup-guide.html) |
| Get a machine ready (tools, auth) | [`runbooks/`](runbooks/README.md) — paired with `scripts/check-*.sh`; required-vs-optional table in [`recommended-tooling.md`](recommended-tooling.md) |
| Move an older project's glossary out of `CONTEXT.md` into `GLOSSARY.md` | [`runbooks/glossary-migration.md`](runbooks/glossary-migration.md) — runs `scripts/migrate-glossary.sh` |
| Understand the directory layout and conventions | [`workspace-structure.md`](workspace-structure.md) (rendered: [`workspace-structure.html`](workspace-structure.html)) |
| Write a human-facing HTML page (doc or slide deck) | [`kit/AUTHORING.md`](kit/AUTHORING.md) — content-only pages on the shared kit; figures: [`kit/DIAGRAMS.md`](kit/DIAGRAMS.md) + `kit/render-check.sh`; every element: [`kit/kit-sample.html`](kit/kit-sample.html) |
| Recreate this workspace from scratch | [`workspace-setup.md`](workspace-setup.md) |
| Know what context to load for a task | [`zoom-model.md`](zoom-model.md) |
| Track a multi-session effort under `work/` | [`work-directory-conventions.md`](work-directory-conventions.md) |
| Measure context and roll sessions over | [`context-budget.md`](context-budget.md) (visual explainer: [`context-budget-explainer.html`](context-budget-explainer.html)) |
| Plan a work item as a node graph and drive it with `plan.sh` | [`plans.md`](plans.md) |
| Leave a steer or review for a running loop from a helper session (`inbox.sh`) | [`inbox.md`](inbox.md) |
| See every work item's status, owner, plan, and what needs you (`board.sh`) | [`scripts/board.sh`](../scripts/board.sh) header comment (`--json`, `--needs-me`, `--write-readme`, `--html`) |
| Decide how much process a change needs — which skills, by size and risk | [`stakes-to-ceremony.md`](stakes-to-ceremony.md) |
| Authenticate to services / add a credential | [`service-access.md`](service-access.md) + [`runbooks/authentication.md`](runbooks/authentication.md) |
| Configure MCP servers (lean-by-default) | [`mcp-setup.md`](mcp-setup.md) |
| Open this host's VS Code from the iPad or another device (`rcode`) | [`remote-ide.md`](remote-ide.md) (what it is, security model) + [`runbooks/remote-ide.md`](runbooks/remote-ide.md) |
| Verify an agent runtime loads the workspace context | [`agent-onboarding-check.md`](agent-onboarding-check.md) (canary + live checks; static test: `scripts/tests/test-agent-entrypoints.sh`) |
| Onboard or navigate a product repo | [`repos-registry.md`](repos-registry.md), [`repo-context/`](repo-context/README.md) |
| Avoid known build/CI/shell traps | [`operational-knowledge.md`](operational-knowledge.md) |
| Record an incident and its learnings | [`postmortems/README.md`](postmortems/README.md) (blameless; agent drafts, human reviews) |

## Developing your product here

| I want to… | Read |
|---|---|
| Capture what the product is (Z0) | root `SPEC.md` + [`system-design.md`](system-design.md) |
| Add a team capability (script/skill/agent/runbook) | [`workspace-structure.md`](workspace-structure.md) → "Authoring a Team Capability" |
| Record why a decision was made | [`adr/README.md`](adr/README.md) (three tiers; `/decision`); the template machinery's own: [`template-adr/README.md`](template-adr/README.md) |
| Know where issues are tracked (what `to-spec`/`to-tickets`/`triage`/`wayfinder` consume) | [`agents/issue-tracker.md`](agents/issue-tracker.md) |
| Set up the optional agent toolchain | [`recommended-tooling.md`](recommended-tooling.md) |

## Developing the template itself

| I want to… | Read |
|---|---|
| See open findings / report one | [rendered backlog page](https://kashman001.github.io/ai-workspace-template/template-workspace-backlog.html) · source [`template-workspace-backlog.html`](template-workspace-backlog.html) (maintenance convention inside; settled cards: [`template-workspace-backlog-archive.html`](template-workspace-backlog-archive.html)) |
| Run the template's test suites | `scripts/tests/` (`test-template-instantiation.sh` clones committed state — commit first) |
| Read retired docs | [`archive/`](archive/) |
| Read the design specs and plans behind template features | [`superpowers/specs/`](superpowers/specs/) · [`superpowers/plans/`](superpowers/plans/) |
