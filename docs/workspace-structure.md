<!--
File: docs/workspace-structure.md
Purpose: The authoritative map of how this workspace is organized — directories, entrypoints, and conventions.
-->

# Dev-AI Workspace Structure (Generic Template)

This document describes a reusable pattern for organizing a **multi-repo
development workspace** that is shared between humans and AI coding agents
(Claude Code, Codex, Copilot, Gemini, etc.).

The workspace is **not a product repo** — it is a coordination layer that
ties together multiple product repos, shared documentation, reusable agent
skills, project work, and prompt templates. Use this as a starting template
when you need to bring several related repos under a single agent-aware roof.

## Contents

- [Why a Workspace?](#why-a-workspace)
- [Design Principles](#design-principles)
- [Top-Level Layout](#top-level-layout)
- [Agent Entrypoints](#agent-entrypoints)
- [IDE and Agent Configuration](#ide-and-agent-configuration)
- [`docs/` — Workspace Documentation](#docs--workspace-documentation)
- [`skills/` — Agent Skills](#skills--agent-skills)
- [`work/` — Active Project Work](#work--active-project-work)
- [`prompt-library/` — Prompt Contracts](#prompt-library--prompt-contracts)
- [`references/` — External References](#references--external-references)
- [`repos/` — Product Repositories](#repos--product-repositories)
- [`scripts/` — Bootstrap and Utility Scripts](#scripts--bootstrap-and-utility-scripts)
  - [Guides and Checks — One Map](#guides-and-checks--one-map)
- [Environment Parameterization](#environment-parameterization)
- [Service Access Pattern](#service-access-pattern)
- [Gitignored vs. Checked In](#gitignored-vs-checked-in)
- [Recommended `CONTEXT.md` Sections](#recommended-contextmd-sections)
- [Bootstrapping Your Own Workspace](#bootstrapping-your-own-workspace)
- [Appendix: Agent Bootstrap Instructions (degraded path)](#appendix-agent-bootstrap-instructions-degraded-path)

---

## Why a Workspace?

When a project spans multiple repos, agents and humans repeatedly waste
effort:

- Re-discovering where things live each session.
- Re-deriving system architecture from scratch.
- Losing context when conversations get compacted.
- Stepping on each other's machine-specific config.
- Re-prompting the same skills/workflows in every session.

A workspace solves this by giving every agent (and every human) a single
known place to find context, skills, and active work — without polluting
the underlying product repos.

## Design Principles

1. **Repos are separate.** Product code lives under `repos/`, each with its
   own git history. The workspace repo never commits product source.
2. **Docs live at the workspace level.** Architecture docs, repo navigation
   files, operational knowledge, and setup guides are workspace artifacts —
   not embedded in individual repos.
3. **Skills are reusable.** Agent skills under `skills/` are shared
   instructions that any agent runtime can discover via `CLAUDE.md`,
   `AGENTS.md`, or equivalent.
4. **Work is tracked in files.** Active project state, runbooks, bug
   registries, and session handoffs live under `work/` so agents and humans
   can resume without re-discovering context.
5. **Environment is parameterized.** Machine-specific paths, credentials,
   and infra identifiers are set via environment variables, not hardcoded
   into tracked files.
6. **Agent-vendor neutral.** Anything checked in must work for any agent
   runtime. Tool-specific config (Claude memory, Codex config) lives in
   user-level locations outside the workspace.

### Before You Add a Teammate

The coordination model is **one developer, many sessions** (TADR-0004).
Session locks, registries, and dispatch records identify sessions by
`user@host`, but liveness and mutual exclusion are machine-local. A second
person breaks these assumptions **silently** — nothing errors, state just
gets stolen or collides:

- **Owner liveness is a local process id.** Another machine's owner in
  `work/<item>/session-state.json` always reads dead, so the item can be
  adopted without the other person noticing.
- **Coordination state is gitignored** (`.context-budget/`), so there is
  zero cross-machine mutual exclusion.
- **Machine-local counters collide in committed files**: session numbers
  (the record's `seq`) in ledgers, ADR numbers in `docs/adr/`.
- **Launcher/ledger are single-writer**: two people rolling over the same
  work item produce merge conflicts in `next-session.md`/`handoff.md`.

Before onboarding a second person, design the shared-liveness mechanism in
an ADR (a committed lease or remote ref — extend, don't weaken, the local
lock) and make numbering collision-proof (`<user>-<n>` or
allocation-on-merge). Until then, treat the workspace as single-user per
work item.

---

## Top-Level Layout

```
<your-project>-dev-ai-workspace/
├── CONTEXT.md                  # Master workspace context (agent instructions,
│                               #   repo index, skills, conventions, constraints)
├── CLAUDE.md -> CONTEXT.md     # Symlink — Claude Code entrypoint
├── AGENTS.md -> CONTEXT.md     # Symlink — Codex / generic agent entrypoint
├── GEMINI.md -> CONTEXT.md     # Symlink — Gemini CLI entrypoint
├── GLOSSARY.md                 # Domain glossary (`## Language`) — read/written by the
│                               #   vendored domain-modeling / grill-with-docs skills
├── README.md                   # Workspace one-pager — short pitch + pointer to CONTEXT.md
├── TEMPLATE_VERSION            # Template generation this workspace was cut from (ISO date;
│                               #   bumped by the template maintainer; docs/template-usage.md §6)
├── .gitattributes              # Keeps scripts LF on every checkout (Windows/WSL safety)
├── .gitignore                  # See "Gitignored vs. Checked In" + Agent Bootstrap section
├── .rgignore                   # Hides archives from ripgrep directory walks (agents' grep
│                               #   tools); a nudge, not a wall — grep -r / git grep ignore it
├── <Project>.code-workspace    # VS Code multi-root workspace definition (if using VS Code)
│
├── docs/                       # Workspace-level documentation
├── prompt-library/             # Prompt contracts for repeated outputs
├── references/                 # External/third-party repos (cloned, gitignored)
├── repos/                      # Product repositories (cloned separately, gitignored)
├── scripts/                    # Workspace bootstrap and utility scripts
├── skills/                     # Agent skill definitions (reusable instructions)
├── work/                       # Active project work (in-flight initiatives)
│
├── mcp-fragments/              # Opt-in MCP server configs, loaded per session (checked in)
│
├── .claude/                    # Claude Code project config (commands/, agents/, settings.json checked in; settings.local.json gitignored)
├── .github/workflows/checks.yml  # CI: scripts/run-checks.sh on push and PR (checked in; delete to opt out)
├── .github/pull_request_template.md  # PR body: what and why, verification evidence, not verified, decision
├── .vscode/                    # VS Code settings and MCP config
│   ├── settings.json           #   Shared IDE settings (checked in)
│   ├── mcp.json.example        #   MCP server config template (checked in)
│   └── mcp.json                #   MCP server config (gitignored, user-specific)
├── .env.example                # Template for required env vars (checked in)
├── .env                        # Local env vars (gitignored)
├── context-budget.env          # Context-budget thresholds + relaunch knobs (checked in, non-secret)
├── plan-tiers.env              # Plan tier policy + per-runtime model knobs (checked in, non-secret; docs/plans.md → "Tiers")
├── .context-budget/            # Context-budget runtime state (gitignored)
└── temp/, tmp/                 # Scratch files (gitignored, created as needed)
```

The root `README.md` is a one-pager for new humans landing in the
workspace: a one-line description of what the workspace coordinates, plus
a "Start here →" pointer to `CONTEXT.md`. Keep it under 20 lines; agents
read `CONTEXT.md`, not `README.md`.

Optional, depending on stack and tooling:

- `.venv/` — Python virtual environment (gitignored) if any tooling is Python.
- `node_modules/` — Node deps (gitignored) if any tooling is JS/TS.
- `.idea/` — JetBrains IDE files (gitignored) if anyone uses IntelliJ/PyCharm.
- `<Project>.code-workspace` — VS Code multi-root workspace file. Substitute
  the equivalent for your editor (JetBrains `.idea/.iml` modules, Neovim
  project file, etc.), or skip if your team uses single-repo editor windows.

---

## Agent Entrypoints

Every supported agent runtime has its own conventional discovery file. To
avoid forking content, use **one master file with symlinks**:

| File | Purpose | How discovered |
|---|---|---|
| `CONTEXT.md` | Master context — repo index, skills, conventions, constraints | Directly |
| `CLAUDE.md` | Symlink → `CONTEXT.md` | Claude Code reads `CLAUDE.md` automatically |
| `AGENTS.md` | Symlink → `CONTEXT.md` | Codex and most other agents read `AGENTS.md` |
| `GEMINI.md` | Symlink → `CONTEXT.md` | Gemini CLI reads `GEMINI.md` |

When a new agent runtime appears with a different discovery file, **add a
symlink** — don't fork the content.

### What `CONTEXT.md` Should Contain

Treat `CONTEXT.md` as the front door for any new agent session. Keep it
concise (it loads into every conversation) and link out for detail:

- **Workspace purpose** — one-paragraph description of what this workspace
  coordinates.
- **Repository layout** — pointer to `repos/` and `docs/repos-registry.md`.
- **Covered repos list** — which repos have context docs under
  `docs/repo-context/`.
- **Workspace skills index** — one-line description of each skill in
  `skills/` and when to invoke it.
- **Work directory convention** — naming pattern (e.g.,
  `work/<project-name>/`).
- **Operational constraints** — distilled rules that prevent silent failures
  (shell portability, DB quirks, tool gotchas).
- **Agent coding principles** — behavioral guidance (simplicity, surgical
  changes, ask before assuming).
- **Agent context discipline** — rules for managing the LLM context window
  (disk is source of truth, demand-load, persist intermediate state).
- **Service access** — pointer to credential framework.
- **Size and stability** — keep the whole file inside the Z0 budget
  (~2–5K tokens, `docs/zoom-model.md`), and keep dates, status and counters
  out of it: they change every session and break prompt caching
  (`docs/context-budget.md` → "Cache the prefix, vary the tail").

---

## IDE and Agent Configuration

The examples below use VS Code and Claude Code. Substitute the equivalents
for your editor and agent runtime — the *pattern* (shared settings checked
in, user-specific config gitignored, templates for new users) applies
regardless of the specific tool.

### `.vscode/` — VS Code

```
.vscode/
├── settings.json               # Shared IDE settings (checked in)
├── mcp.json.example            # MCP server config template (checked in)
└── mcp.json                    # MCP server config (gitignored, user-specific)
```

- **`settings.json`** (checked in) — language/IDE settings that everyone
  benefits from (formatters, language server config, etc.).
- **`mcp.json`** (gitignored) — MCP server definitions for tools like Jira,
  Confluence, GitHub, YouTube transcripts, etc. Points to user-local or
  workspace-local wrapper scripts.
- **`mcp.json.example`** (checked in) — template so new users can copy and
  customize.
- **`<Project>.code-workspace`** (optional; not shipped — create it if you
  want one, checked in) — VS Code multi-root workspace file. Registers each
  product repo as a workspace root for IntelliSense, search, and debugging.

### `.claude/` — Claude Code (Project-Level)

```
.claude/
├── agents/                     # Subagent profiles with scoped toolsets (checked in)
├── commands/                   # Slash-command shortcuts for workspace skills (checked in)
├── settings.json               # Template-owned hook wiring + statusLine (committed)
└── settings.local.json         # Personal permission allowlist (gitignored)
```

`settings.json` (committed) carries only template-owned wiring — the
context-budget hooks and statusLine (`docs/context-budget.md` → "Vendor hook
deployments") — so it updates with `git pull` like every other runtime's hook
deployment. Personal settings live in `settings.local.json` (gitignored —
permissions are a personal trust decision), seeded from the starter template
`settings.json.example` by `scripts/setup.sh`. Claude Code merges both files;
never copy the hooks into the local file, or each hook fires twice.

**`agents/`** (checked in) holds subagent profiles — narrow-toolset children a
lean parent session delegates to (e.g. `repo-navigator`: read-only navigation
via the graphify graph). Part of the lean-loading model explained in
`docs/mcp-setup.md` → "Core vs. fragments"; the opt-in server side of that
model lives in `mcp-fragments/`.

### User-Level Files (Outside the Workspace)

These live under the user's home directory and are never checked in:

| Path | Tool | Purpose |
|---|---|---|
| `~/.claude.json` | Claude Code | Global settings and project registry |
| `~/.claude/projects/<id>/memory/` | Claude Code | Persistent per-project memory |
| `~/.codex/config.toml` | Codex | Global config including MCP server registrations |
| `~/.mcp-scripts/` | Codex / Claude | User-local wrapper scripts that launch MCP servers |
| `~/.pgpass`, `~/.aws/`, etc. | Various (Postgres, AWS CLI, …) | Credential files for external services — examples only; use whatever your stack needs |

**Important:** persist *project state* (decisions, design notes, in-flight
work) in `work/`, not in agent-specific memory stores. Memory stores are
fine for personal preferences ("I'm a data scientist") but not for shared
project context.

---

## `docs/` — Workspace Documentation

```
docs/
├── workspace-structure.md      # This file — the workspace organization map
├── workspace-setup.md          # How to recreate this workspace from scratch
├── repos-registry.md           # Product repo registry (symlinked from repos/README.md)
├── system-design.md            # Multi-repo system architecture overview
├── operational-knowledge.md    # Distilled rules that prevent silent failures
├── service-access.md           # Credential framework: vault backends, verify commands
├── mcp-setup.md                # MCP server configuration guide
├── context-budget.md           # Context measurement, dumb-zone thresholds, rollover + relaunch
├── plans.md                    # Plans: node-file format, plan.sh verbs, tiers, replans
├── inbox.md                    # Work-item inbox: helper entries for the loop owner (inbox.sh)
│
├── kit/                        # HTML kit for human-facing pages: kit.css/kit.js, AUTHORING.md + DIAGRAMS.md rules,
│                               #   check-links.sh, render-check.sh, kit-sample.html
│
├── adr/                        # This project's decision records, ADR-NNNN (Tier 3 of the decision scheme)
├── template-adr/               # The template machinery's decision records, TADR-NNNN (arrive with syncs)
├── postmortems/                # Blameless incident write-ups
├── agents/                     # Per-repo config the engineering skills consume
│   └── issue-tracker.md        #   Tracker conventions incl. wayfinder map operations
│
└── repo-context/               # Per-repo architecture and navigation docs
    ├── README.md               #   Index of covered repos
    ├── _templates/             #   Skeletons copied into each repo folder
    └── <repo>/                 #   One folder per covered repo
        ├── code-structure.md   #   Factual navigation ("where is it?")
        ├── design.md           #   Architecture and design ("how does it fit?")
        └── api.md              #   Public surface (service / library / CLI)
```

### Why Per-Repo Context Docs?

When agents work inside a repo, they need orientation faster than
"read every file." Three short docs per repo answer the common questions:

- **`code-structure.md`** — a factual map: where modules live, what each
  directory does, how to find specific functionality.
- **`design.md`** — architecture and component boundaries: how the pieces
  fit together, what's a separate process vs. a library, why.
- **`api.md`** — the repo's public surface (service endpoints, library
  exports, or CLI commands — whichever applies).

Generate them with the **`onboard-repo`** workflow (`/onboard-repo <repo-name>`,
backed by `scripts/onboard-repo.sh` and the skeletons in
`docs/repo-context/_templates/`); each doc carries a provenance block (date +
source commit) and `scripts/check-repo-context.sh` flags when the code has moved
past it. Refresh with `scripts/onboard-repo.sh <repo> --refresh`. They are
workspace artifacts, not committed back to the product repos.

---

## `skills/` — Agent Skills

Reusable workflow definitions any agent runtime can read. Each skill is a
folder with at least a `SKILL.md` describing:

- **When to use** the skill (trigger conditions, examples).
- **Inputs and prerequisites.**
- **Step-by-step workflow.**
- **Outputs and where they land** (typically a `work/<project>/` folder).
- **State and resumption** — where intermediate state is persisted.

```
skills/
├── checkpoint/                 # Session-boundary wrap-up + hand-off doc
├── session-rollover/           # Deliberate handoff when the context budget hits WARN/STOP
├── create-work-item/           # Scaffold a work/<project>/ dir (README + launcher + ledger)
├── decision-log/               # Capture the why (commit trailer → note → ADR)
├── design-for-testability/     # Advisory design-time testability interrogation
├── doc-review/                 # Multi-perspective review of a technical document
├── onboard-repo/               # Onboard a repo: registry + index + context docs
├── plans/                      # Create / reconcile / replan a work item's plan (plan.sh writes)
├── research-wave/              # Parallel research, each result independently fact-checked
├── rlm/                        # Recursive Language Model loop for huge contexts
├── to-spec/                    # Conversation → effort spec (adapted from mattpocock/skills)
├── to-tickets/                 # Plan/spec → tracer-bullet tickets (adapted)
├── triage/                     # Triage state machine (adapted)
├── wayfinder/                  # Map-of-decision-tickets planning (adapted)
├── writing-for-agents/         # Style guide for agent-consumed docs (adapted)
├── tdd/, grill-with-docs/, …   # Vendored Matt Pocock engineering set — see skills/vendored-skills.md
├── security-and-hardening/, …  # Vendored Addy Osmani lifecycle set (same catalog)
├── unslop/, why/, …            # Vendored pstack skills (same catalog)
└── <your-domain-skills>/       # Project-specific workflows
```

The template ships with the native skills above (`checkpoint`,
`session-rollover`, `create-work-item`, `decision-log`, `design-for-testability`,
`doc-review`, `onboard-repo`, `research-wave`, `rlm`), the adapted
`to-spec`/`to-tickets`/`triage`/`wayfinder`/`writing-for-agents`, and the
vendored [mattpocock/skills](https://github.com/mattpocock/skills) engineering
set, eight lifecycle skills from
[addyosmani/agent-skills](https://github.com/addyosmani/agent-skills)
(security, observability, launch, CI/CD, …) and ten from
[pstack](https://github.com/cursor/plugins/tree/main/pstack) (`unslop`,
`why`, `blast-radius`, a per-repo verification-skill generator, …) — one-liners,
slash-command map, refresh workflow (`scripts/sync-vendored-skills.sh`, one
script for all three upstreams), and licenses in `skills/vendored-skills.md`;
add your own alongside them. Which of them a given change needs — tweak,
small, big or fuzzy, irreversible — is `docs/stakes-to-ceremony.md`, which
also carries the adoption advice for a new workspace (gradual, verification
first, prune what you don't use). `decision-log` captures decision provenance — the
*why* code can't record — as ephemeral notes under `work/<project>/decisions.md`,
promoted to committed ADRs under `docs/adr/` for lasting-weight decisions.

Skills are agent-vendor-neutral — write them in plain Markdown with no
runtime-specific syntax. List each skill in the `CONTEXT.md` "Workspace
Skills" section with a one-line description so agents can discover them.

### Generic vs. Domain-Specific Skills

- **Generic** (`checkpoint`, `decision-log`, `onboard-repo`, `rlm`) — useful in any project.
- **Domain-specific** — workflows particular to your problem domain
  (testing methodology, bug triage pipeline, deployment runbooks). These
  carry the project's institutional knowledge.

### Authoring a Team Capability

When your team needs its own capability for common product work — "run the
test suite", "test component A", "run the performance suite" — pick the
container by what executes it:

- **Deterministic and runnable** → a script in `scripts/`. If it has
  external prerequisites, guard them (see "required" below).
- **Agent workflow** (judgement, multiple steps, tool use) → a skill in
  `skills/<name>/SKILL.md`, plus the wiring below.
- **Needs its own toolset or isolation** (heavy MCP servers, scoped
  permissions) → a subagent profile in `.claude/agents/` (see "`.claude/` —
  Claude Code (Project-Level)").
- **Human-only steps** (dashboards, interactive logins) → a runbook in
  `docs/runbooks/`, listed in its `README.md` index with its paired check
  script if one exists.

A `scripts/` CLI that **agents** call follows the agent-facing CLI contract
(`scripts/jev.sh` is the worked example):

- **Machine-readable output** — JSON on stdout (a `--json` flag, or JSON
  only, as jev does); human text and errors on stderr.
- **Documented exit codes** — each non-zero code means one thing, listed in
  the header comment and `--help`.
- **A `--check` preflight** — reports whether the CLI can run here (binary,
  key, service) without doing the work.
- **Loud errors** — one stderr line naming what failed and what to do; never
  a silent empty success.
- **Introspection** — `--help` (and a list verb, if it has several) tells an
  agent what it can do without reading the source.
- **Verify the output, not the exit code** — its test asserts on what it
  printed, and agents using it check the result they got.

It also ships a sibling `skills/<name>/SKILL.md` saying when to reach for it
and what to do on each exit code (`skills/jev/` is the pattern), wired like
any other skill below.

A new **skill** takes two mechanical wiring steps, or agents won't find it:

1. **Commands mirror** — add `.claude/commands/<name>.md` (frontmatter:
   `description`, `argument-hint`; body: the `$ARGUMENTS` line and a
   pointer to `skills/<name>/SKILL.md`, plus any Claude-Code-only boundary
   rule — at most 4 non-blank lines, no lists or step sequences;
   `check-drift.sh` flags a wrapper that restates its skill). Copy
   `.claude/commands/checkpoint.md` as the pattern. This gives Claude Code
   the `/<name>` shortcut; other runtimes read the skill via `CONTEXT.md`.
2. **`CONTEXT.md` listing** — one line in its "Workspace Skills" section
   (name, one-line trigger/description). This list is hand-maintained; a
   skill absent from it is invisible to every non-Claude runtime.

A **user-invoked-only** skill (`disable-model-invocation: true` in its
frontmatter) also needs `skills/<name>/agents/openai.yaml` with
`policy: allow_implicit_invocation: false`, or Codex fires it on its own.
Copy an existing one; `scripts/tests/test-agent-entrypoints.sh` (E6) fails
when the two switches disagree. Prefer user-invoked for any procedure a
person or a script starts by name (session mechanics, setup, advisory
interrogations): a model-invoked description is weighed on every turn, and
`scripts/check-skill-descriptions.sh` fails the gate once their total passes
its budget.

To make a capability **required** — "run the tests before finishing a
branch" as a non-negotiable — put its prerequisites in the manifest: a `req`
line in `scripts/check-dependencies.sh` per binary it needs, a required
block in `scripts/check-service-access.sh` per service, and a row in
`docs/recommended-tooling.md` → "Required for everyone". The check scripts
then fail (exit 1) on any machine missing it, instead of the capability
failing mid-task.

A new **check** — a `check-*` script, a hook, a lint verb like `plan.sh
check` — ships with a suite under `scripts/tests/` that feeds it bad input
and asserts it fails: the exit code (or, for a warn-only check, its
`Status:` line) and the reason line it prints. A check that has never been
seen to fail may be unable to; the suite proves it can. Assert the passing
case too, so the suite tells the two apart. `scripts/run-checks.sh` picks
the suite up by name.

Before writing the `SKILL.md`, consult the `writing-for-agents` skill for
style; keep the skill agent-vendor-neutral (plain Markdown, no
runtime-specific syntax).

---

## `work/` — Active Project Work

```
work/
├── <project-name>/             # One folder per project
│   ├── README.md               #   Project intent and current state
│   ├── inbox/                  #   Helper entries for the loop owner (scripts/inbox.sh)
│   └── <project-specific files>
```

**Naming convention:** `work/<project-name>/`, with hyphens separating
words within the project name.

**Standard backbone:** each work directory has a durable `README.md`, a forward
launcher (`next-session.md`) and an append-only ledger (`handoff.md`), per
`docs/work-directory-conventions.md`. Scaffold one with
`skills/create-work-item/SKILL.md`.

**Content boundary:** work directories are scoped to the project and owned
by the relevant skill. `CONTEXT.md` may *name* a work directory as a
location pointer but must not list its internal files. File-level structure
belongs in the skill's `SKILL.md`.

**Why this matters for agents:** work directories are where intermediate
state survives context compaction. After producing or consuming any state
that future sessions need, persist it to a file in the relevant work
directory.

---

## `prompt-library/` — Prompt Contracts

Reusable prompt templates that define the output contract for repeated
generation tasks (e.g., per-repo context docs).

```
prompt-library/
└── <output-type>/
    ├── README.md               # Guidance for producing this output
    └── base.prompt.md          # The base prompt contract
```

Skills reference these contracts so the output format stays consistent
across generations and agents.

---

## `references/` — External References

```
references/
├── README.md                   # Registry of external repos (checked in)
├── *.md                        # Vendored checklists the Addy Osmani skills link to (checked in)
└── <cloned-repo>/              # Gitignored
```

A registry of third-party repos (research code, reference implementations,
training material) that the team finds useful. The registry is checked in;
the clones are gitignored. The Markdown files beside the README are vendored
checklists (security, performance, observability, accessibility, definition
of done, orchestration patterns) that several vendored skills reach with
`../../references/<file>.md`; they are tracked (`!references/*.md`) and
refreshed by `scripts/sync-vendored-skills.sh`.

---

## `repos/` — Product Repositories

Each product repo is cloned here as a separate git repository. The `repos/`
folder itself is gitignored except for a single `README.md` symlink to
`docs/repos-registry.md`. This requires an explicit exception in
`.gitignore`:

```gitignore
repos/*
!repos/README.md
```

Use `repos/*` (the contents) rather than `repos/` (the directory). The
directory-form negation is unreliable across git versions; the
contents-form negation always works.

### Repo Registry Pattern

Keep one canonical registry at `docs/repos-registry.md` listing:

- Repo name and host (GitHub, GitLab, Bitbucket, etc.)
- Clone URL (SSH preferred)
- Default branch
- One-line purpose
- Network requirements (VPN, SSH key, etc.)
- Whether covered by context docs

`scripts/setup.sh` symlinks `repos/README.md` → `docs/repos-registry.md` so
the registry is discoverable from inside `repos/`.

### Primary vs. Optional Repos

Split repos into two tiers:

- **Primary** — required for the workspace to be useful.
- **Optional** — listed in the registry, cloned only when a developer needs
  them.

Note: `setup.sh --clone-repos` currently clones **every** clone URL found in
the registry, regardless of tier — the tier split is guidance for humans
until the script learns to filter.

### Handling Mixed Hosts and Restricted-Network Repos

Real projects often have repos on different hosts, or one repo behind a VPN
or corporate firewall. Two patterns work well:

1. **Document network requirements in the registry.** Add a `Network`
   column noting "VPN required", "SSH key X", or "GitHub PAT scope Y".
   `setup.sh` can skip restricted repos by default and emit instructions.
2. **Use a mirror when one exists.** If a VPN-only repo is mirrored to a
   reachable host (e.g., a GitLab repo mirrored to Bitbucket/GitHub), list
   both in the registry under distinct local directory names
   (`repos/foo/`, `repos/foo_mirror/`) so developers can pick whichever
   matches their network access. Note in the registry which is canonical.

---

## `scripts/` — Bootstrap and Utility Scripts

```
scripts/
├── setup.sh                       # Workspace bootstrap (env, symlinks, optional cloning)
├── setup-vscode-rules.py          # Add the Copilot terminal auto-approve rules to VS Code User settings (setup.sh offers it)
├── check-dependencies.sh          # Required/recommended tool preflight
├── check-workspace-structure.sh   # Structural validation against this doc
├── check-service-access.sh        # Credential/service access preflight checker
├── check-repo-context.sh          # Warn-only repo context freshness check
├── check-ledger.py                # Work-item ledger shape validation (newest-first, well-formed blocks)
├── check-bookkeeping.sh           # Changed launchers keep START HERE; changed decisions.md: dated note headings, none removed
├── check-shell-idioms.py          # Shell lint: BSD-only sed/stat, multi-byte brackets, hook suites that keep WORKSPACE_ROOT
├── check-backlog-counts.sh        # Template backlog scorecard numbers match the cards
├── check-secrets.sh               # gitleaks over what the checkout changes vs upstream (unpushed commits + edits)
├── check-drift.sh                 # Staleness sweep: dead doc paths and links, aged gotchas, CONTEXT.md size, docs index, vendored age, wrappers, copied figures, slash commands
├── check-plans.sh                 # Run plan.sh check on every committed plan
├── check-skill-descriptions.sh    # Model-invoked skill descriptions stay under a byte budget
├── run-checks.sh                  # Run every tests/ suite and check-* script; --fast for pre-commit
├── ci-change-scope.sh             # Changed paths → check tier: `light` (bookkeeping), `docs` (Markdown outside code), `full`; --explain says why
├── linux-suites.sh                # Run the suites on Linux in Docker (by hand; slow) — the cross-platform gate
├── git-hooks/pre-commit           # Pre-commit hook: gitleaks; opt-in run-checks.sh --fast
├── git-hooks/commit-msg           # Warns when a commit message has no Decision: line
├── onboard-repo.sh                # Mechanical half of repo onboarding
├── build-guide-html.sh            # Regenerate docs/workspace-structure.html
├── context-budget.sh              # Measure agent-session context usage vs threshold
├── fleet.sh                       # Sub-agent fleet: per-child sweep + dispatch records/contract
├── context-inspect.sh             # Break down what fills a session's context window
├── context-experiment.sh          # Reproducible headless context experiment harness
├── link-local-work.sh             # Share ignored work/<item>/ dirs into a worktree by symlink (L45)
├── launch-next-session.sh         # Relaunch a rollover successor seeded with the bootstrap prompt
├── copilot.sh                     # Start Copilot CLI by hand with the workspace's per-run allow rules
├── attach-session.sh              # Re-attach a chained rollover successor to its work item
├── session-loop.sh                # Supervisor: run a chain of rollover sessions unattended
├── inbox.sh                       # Work-item inbox: helpers add entries, the loop owner closes them
├── board.sh                       # Workspace board: one row per work item; --needs-me, --write-readme, --html
├── statusline-context-budget.sh   # Claude Code statusLine: work-item role + last measurement
├── diff-review.sh                 # Open a commit, range, or working tree as a directory diff (symlink-safe)
├── sync-vendored-skills.sh        # Refresh the vendored skills (Matt Pocock, Addy Osmani, pstack) from upstream clones
├── migrate-glossary.sh            # Move an older project's CONTEXT.md glossary to GLOSSARY.md (on a branch)
├── remote-ide.sh                  # This host's VS Code in another device's browser over Tailscale HTTPS (up/down/doctor/…)
├── rcode                          # `rcode [folder]`: open a folder in that VS Code (front end for remote-ide.sh open)
├── gh-shim/gh                     # Optional gh account-routing PATH shim (several gh logins; routes file outside git)
├── hooks/                         # Per-runtime in-band WARN/STOP hooks
│   ├── secret-read-guard.sh       #   refuses a shell command that prints a secret value, every runtime
│   └── context-budget-*-hook.sh   #   claude/codex/gemini/opencode/copilot(+vscode) + shared lib
├── mcp/                           # Workspace-local MCP servers
│   ├── youtube-transcript.sh      #   YouTube MCP launcher
│   └── youtube_transcript_mcp.py  #   YouTube metadata/caption server
└── tests/                         # Automated workspace tests (one suite per feature area — see ls)
```

**Required scripts** (start with these):

- `setup.sh` — dependency preflight, then bootstrap: creates `.env` from
  `.env.example`, the required symlinks (`CLAUDE.md`, `AGENTS.md`,
  `GEMINI.md`, `repos/README.md`), the per-user config copies (`.mcp.json`,
  `.claude/settings.local.json`) after first adding any missing required
  `.gitignore` rules (`scripts/lib/required-ignores.txt`, append-only), seeds
  Copilot folder trust, offers (y/N,
  interactive runs only) to add the Copilot-in-VS-Code auto-approve rules to
  VS Code User settings via `setup-vscode-rules.py`, optionally clones repos.
- `check-dependencies.sh` — the required-vs-optional tooling manifest:
  `req` lines (git, gh, jq, hook wiring) exit 1 when missing; `rec` lines
  (e.g. `yt-dlp` for the YouTube MCP server) warn only. Human-readable view:
  `docs/recommended-tooling.md` → "Required for everyone".
- `check-service-access.sh` — verifies service credentials are reachable
  (database, cloud CLI, Atlassian, etc.); required services (today: GitHub
  via `gh`) exit 1 when unreachable, optional ones only degrade the status.
  Tested by `scripts/tests/test-check-service-access.sh`.
- `check-workspace-structure.sh` — validates that documented directories
  exist, symlinks resolve, scripts are executable, the repo-context doc
  templates are present, every top-level entry in the `scripts/` tree above
  exists, `repos/README.md` is not git-ignored, the required `.gitignore`
  rules are present in the committed `.gitignore` (a machine-local exclude
  file does not count), no tracked file sits under one, and every tracked
  shebang script has an `eol=lf`
  `.gitattributes` rule (git repos only), and the generated guide HTML
  matches its Markdown source (sha1 freshness warning).
  (It does **not** reconcile the registry against the on-disk repos.)
  Tested by `scripts/tests/test-check-workspace-structure.sh`.
- `check-ledger.py` — validates every `work/<project>/` ledger: each
  `# Session Handoff` heading is well-formed (both title conventions),
  none is buried inside the purpose comment, blocks run newest-first by
  session number and date, and `handoff-archive.md` holds nothing newer
  than `handoff.md`. Mutation-tested by
  `scripts/tests/test-check-ledger.py`.
- `check-drift.sh` — read-only staleness sweep, one `DRIFT`/`WARN` line
  per finding, exit 1 on any `DRIFT`: backticked `docs/`, `skills/`,
  `scripts/` paths in tracked `.md` files that don't exist (skips `work/`,
  `docs/archive/`, `docs/superpowers/`; ADR hits are `WARN`, since ADRs are
  history; known false alarms live in the script's `ALLOW` list, one reason
  each), `docs/operational-knowledge.md` entries past their 6-month review
  age, `CONTEXT.md` over 16,000 bytes (~4K tokens, the Z0 target; when
  over, move content to its proper home first, then condense, and raise the
  limit only with a stated reason),
  `docs/` entries missing from `docs/README.md`, vendored skills pinned to
  an upstream commit over 60 days old (`WARN`), `.claude/commands/`
  wrappers that restate their skill (a list, a step sequence, an arrowed
  flow, or a body over `WRAPPER_MAX_LINES`, 4), a `WARN`/`STOP` threshold
  written as `NNNK` or a "session floor" figure that disagrees with its
  canonical home (`context-budget.env`; `docs/context-budget.md` →
  "Session floor"), and backticked `/<name>` commands that resolve to no
  wrapper and no skill (runtime built-ins in `SLASH_ALLOW`). The last two
  skip ADRs and vendored files. Checkpoint step 1 runs it;
  CI runs it on every push and weekly. Tested by
  `scripts/tests/test-check-drift.sh`.
- `check-plans.sh` — runs `plan.sh check` on every committed plan
  (`work/<item>/plans/NN-<slug>/`; older flat `plans/*.md` files are
  skipped), one line per plan, exit 1 when any fails. Puts plan lint in the
  gate, so a broken plan nobody is working on still fails. Tested by
  `scripts/tests/test-check-plans.sh`.
- `check-skill-descriptions.sh` — sums the `description:` bytes of every
  model-invoked `skills/*/SKILL.md` (one without `disable-model-invocation:
  true`), prints them largest first, exit 1 over `SKILL_DESC_MAX_BYTES`
  (7,500: the trimmed total rounded up, so a new model-invoked skill forces
  a trim or a user-invoke swap, with the reason in the commit). Every such
  description is weighed by the runtime on every turn. Tested by
  `scripts/tests/test-check-skill-descriptions.sh`.
- `run-checks.sh` — runs every `scripts/tests/test-*` suite and every
  `scripts/check-*` script (via `bash`/`python3`, so the exec bit doesn't
  matter), one `PASS`/`FAIL`/`SKIP` line each plus a total; exit 0 only if
  nothing failed. `--fast` leaves out checks marked `# run-checks: slow`
  (over ~3s or networked) — that tier runs in the pre-commit hook
  `scripts/git-hooks/pre-commit` when opted in (`workspace.precommitChecks`); CI (`.github/workflows/checks.yml`) runs
  `--tier <t>` with the tier `ci-change-scope.sh` gives. `--tier light|docs|full`
  runs the checks tagged `# run-checks: tier=<t>` at or below it (untagged =
  `full`; `light` ⊂ `docs` ⊂ `full`); without `--tier`, a local run takes the
  tier from `ci-change-scope.sh --checkout` and `--all` forces `full`. Tag a
  check `tier=docs` when it reads real-tree Markdown outside code; to audit,
  run `--all` in a clone with every such file replaced by junk and tag each
  check whose result changes (R12 in `test-run-checks.sh` pins the list). A check exits 77 to skip (last output line is the reason)
  when it needs something the machine lacks; under CI a skip fails the run
  unless the check carries `# run-checks: may-skip-in-ci`. New checks are picked up by name —
  no list to update; each must ship with a suite that makes it fail
  ("Authoring a Team Capability"). Adopter setup: `docs/template-usage.md` → "Automatic
  checks (pre-commit and CI)". Tested by `scripts/tests/test-run-checks.sh`.
- `session-loop.sh` — the session-loop supervisor: launches a work item's
  successor sessions one after another, unattended, gating each handover on
  the rollover sentinel and the session counter rather than on the child's
  exit code. Refuses to start while a fast check fails. Bounded by a max-session count; see `docs/context-budget.md` →
  "The supervisor".

**Recommended scripts** (add as the workspace matures):
- `diff-review.sh` — open a commit, a range, or the uncommitted working tree
  (`-w`) as a directory diff for review; wraps `git difftool` with the
  symlink-safe `--no-symlinks` flag and the blocking `bcomp` launcher. See
  `docs/operational-knowledge.md` → "Diff Review Workflow".
- `scripts/mcp/` — checked-in, credential-free local MCP servers or launchers
  that are safe to share across runtimes. The template ships a YouTube
  transcript server backed by `yt-dlp`.
- The template ships `scripts/tests/test-parameterization.sh` for catching
  parameterization regressions (version-pinned tool paths, personal
  identifiers in tracked files) — configure its `PII_PATTERNS` when
  instantiating.

### Guides and Checks — One Map

Every control in the workspace is either a **guide** (text an agent or
person reads before acting) or a **check** (something that runs and fails).
A guide with no check depends on someone remembering it; a check nobody runs
guards nothing. This table lists both, with when each runs. The framing comes
from the harness-engineering article (`work/harness-engineering/source-notes.md`).

"Gate" below means `scripts/run-checks.sh`: full in CI
(`.github/workflows/checks.yml`, on push, PR, and weekly; a bookkeeping-only
or docs-only change, in CI or locally, runs only the checks tagged for its tier
— `light` or `docs` — per `scripts/ci-change-scope.sh`; `--all` forces the
full set), `--fast` in the pre-commit hook (`scripts/git-hooks/pre-commit`) when
opted in.

| Control | What it guards | Guide or check | Script or judgement | When it runs |
|---|---|---|---|---|
| `CONTEXT.md` (+ `CLAUDE.md`/`AGENTS.md`/`GEMINI.md` symlinks) | How agents work here | Guide | Judgement | Every session (loaded by the runtime) |
| `GLOSSARY.md` | The domain language — terms and aliases to avoid | Guide | Judgement | When naming a domain concept (CONTEXT.md points to it) |
| `skills/*/SKILL.md` | How to run each workflow | Guide | Judgement | When a skill is invoked |
| `scripts/tests/test-agent-entrypoints.sh` | Entrypoint symlinks reach `CONTEXT.md`; each `SKILL.md` has the `name`/`description` frontmatter runtimes find it by | Check | Script | Gate (fast) |
| `skills/writing-for-agents/SKILL.md` | How skills and agent docs are written | Guide | Judgement | By hand, before editing `skills/` |
| `docs/operational-knowledge.md` | Known build/shell/tool traps | Guide | Judgement; repeats become checks via `**Enforced by:**` | Before debugging; written at checkpoint |
| `docs/adr/`, `docs/template-adr/` | Lasting decisions — the project's, and the template machinery's | Guide | Judgement | When a decision is promoted |
| `work/<item>/decisions.md`, `Decision:` commit trailers | Why a choice was made | Guide | Judgement | Each decision; reviewed at checkpoint |
| `scripts/check-workspace-structure.sh` | Dirs, symlinks, exec bits, scripts/ tree entries, guide HTML freshness | Check | Script | Gate (fast); after setup |
| `scripts/check-dependencies.sh` | Required tools installed | Check | Script | Gate (fast); `setup.sh` |
| `scripts/check-service-access.sh` | Service credentials reachable | Check | Script | Gate (full only); before service work |
| `scripts/check-repo-context.sh` | Per-repo context docs not stale (warn only) | Check | Script | Gate (fast) |
| `scripts/check-ledger.py` | Work-item ledger shape | Check | Script | Gate (fast); after each ledger write (checkpoint, rollover) |
| `scripts/check-shell-idioms.py` | Shell idioms that break on Linux or under `LC_ALL=C`; hook suites unset `WORKSPACE_ROOT` | Check | Script | Gate (fast) |
| `scripts/check-backlog-counts.sh` | Template backlog scorecard matches its cards | Check | Script | Gate (fast) |
| `scripts/check-drift.sh` | Dead doc paths and links, aged gotchas, `CONTEXT.md` size, docs index, vendored age, wrappers, copied figures, slash commands | Check | Script | Gate (full only, and weekly); checkpoint step 1 |
| `scripts/tests/test-*` | Each script's behaviour, and doc–script agreement (`test-doc-consistency.sh`) | Check | Script | Gate (fast unless marked slow) |
| `scripts/run-checks.sh` | Runs every check and suite above | Check (runner) | Script | Pre-commit (opt-in), CI, by hand |
| `scripts/plan.sh check` | A plan's node files are well-formed | Check | Script | Plan create/reconcile/replan, rollover, each `session-loop.sh` turn |
| `scripts/check-plans.sh` | `plan.sh check` on every committed plan | Check | Script | Gate (fast) |
| `scripts/check-skill-descriptions.sh` | Model-invoked skill descriptions under their byte budget in total | Check | Script | Gate (fast); when adding a skill |
| Context-budget hooks (`scripts/hooks/`, wired in `.claude/settings.json`, `.codex/config.toml`, `.gemini/settings.json`, `.github/hooks/`, `.opencode/plugins/`) | Session size: WARN at 160K, STOP at 200K | Check | Script | Session start, each tool call or turn, session end |
| `scripts/hooks/secret-read-guard.sh` (wired in the same configs, plus `.agents/hooks.json`) | No shell command prints a secret value | Check | Script | Before each shell tool call |
| `scripts/git-hooks/commit-msg` | A commit message records its `Decision:` (warn only) | Check | Script | Each commit |
| `scripts/context-budget.sh record` | Same, at a work-unit boundary | Check | Script | By hand (agent), each work unit |

Gaps the table showed, filed as cards: committed plans were linted only when a
session touched them — fixed by `check-plans.sh` (L64); nothing
checked that each `SKILL.md` has the `name`/`description` frontmatter runtimes
need to find it — fixed by a case in `test-agent-entrypoints.sh` (L65). The judgement-only guides (ADRs, `decisions.md`,
trailers) are judgement by design.

---

## Environment Parameterization

A `.env` file at the workspace root holds machine-specific values. It is
**gitignored**; a tracked `.env.example` template lists every required
variable with placeholder values.

### What Goes in `.env`

- Tool paths (especially for keg-only Homebrew packages, JDK versions, etc.)
- Database hosts, ports, and DB names
- Cloud identifiers (account IDs, subscription GUIDs, project IDs)
- Credential file locations (e.g., `PGPASSFILE`)

### What Does *Not* Go in `.env`

- **Credentials themselves** — passwords, API keys, tokens. These belong in
  the OS keychain / vault, retrieved on demand by scripts.

### What Tracked Files May Contain

- **Infrastructure identifiers** — account IDs, resource group names, DB
  usernames. Safe to include in tracked docs and runbooks; they are useless
  without credentials and provide operational context.
- **Never:** passwords, API keys, tokens, connection strings with embedded
  passwords.

Enforce this with `scripts/tests/test-parameterization.sh` (ships with the
template; add project-specific patterns as they emerge).

---

## Service Access Pattern

When the workspace integrates with external services (Atlassian, cloud
providers, internal databases), use a **vault-backed credential
framework**:

1. Credentials live in the OS keychain or equivalent vault (macOS Keychain,
   Linux `secret-tool`/`pass`, Windows Credential Manager).
2. A registry file (`docs/service-access.md`) documents each service with:
   - Vault key name
   - Username/account
   - Retrieve command (e.g., `security find-generic-password ...`)
   - Verify command (a low-impact API call to confirm access)
3. A local cache file (`.service-access.local.json`, gitignored) records
   the resolved retrieve commands so agents don't re-discover them.
4. `scripts/check-service-access.sh` performs preflight checks and
   regenerates the cache.

### Minimum Registry Entry Shape

A `docs/service-access.md` entry should give an agent or human everything
needed to authenticate and verify access without guessing:

```markdown
### Atlassian (Jira / Confluence)

- **Scope**: personal   <!-- personal (each member's own credential) | shared (team vault — see docs/service-access.md → "Shared credentials — the team-vault interface") -->
- **Vault key**: `atlassian-api-token`
- **Username**: `you@example.com`
- **Retrieve cmd** (macOS): `security find-generic-password -s atlassian-api-token -w`
- **Verify cmd**: `curl -su "$USER:$TOKEN" https://your-org.atlassian.net/rest/api/3/myself`
- **Used by**: MCP `atlassian-*` servers; `scripts/<your-script>.sh`
- **Rotation**: every 90 days; rotate at id.atlassian.com → Account → Security
```

This keeps credentials out of `.env`, out of tracked files, and out of
agent conversation history.

---

## Gitignored vs. Checked In

| Path | Checked in? | Why |
|---|---|---|
| `CONTEXT.md`, `CLAUDE.md`, `AGENTS.md`, `GEMINI.md` | Yes | Agent entrypoints (the last three are symlinks → `CONTEXT.md`) |
| `GLOSSARY.md` | Yes | Domain glossary shared by every agent and the vendored skills |
| `<Project>.code-workspace` | Yes | Shared VS Code workspace definition (VS Code only — create per project if used; not shipped in the template) |
| `docs/`, `skills/`, `prompt-library/` | Yes | Shared documentation and skills |
| `work/` | Yes | Project work and persisted state |
| `references/README.md` | Yes | Registry of external repos |
| `repos/README.md` | Yes (symlink) | Registry of product repos |
| `scripts/` | Yes | Bootstrap and utility scripts |
| `.vscode/settings.json` | Yes | Shared IDE settings |
| `opencode.json`, `.opencode/` | Yes | Shared OpenCode config and plugins |
| `.gemini/settings.json` | Yes | Shared Gemini CLI config (graphify, context-budget and secret-read-guard hooks, telemetry) |
| `.rgignore` | Yes | Archives (`docs/archive/`, `handoff-archive.md`, the backlog archive) out of ripgrep directory walks; name a file to search it anyway |
| `.env.example` | Yes | Template for required env vars |
| `context-budget.env` | Yes | Non-secret context-budget thresholds + relaunch knobs (a count is never a credential) |
| `plan-tiers.env` | Yes | Plan tier policy and per-runtime model aliases (`docs/plans.md` → "Tiers"); a model name is not a secret |
| `.mcp.json.example` | Yes | Template for project-level MCP config |
| `.vscode/mcp.json.example` | Yes | Template for VS Code MCP config |
| `.claude/settings.json` | Yes | Committed Claude Code hook wiring + statusLine (template-owned) |
| `.claude/settings.json.example` | Yes | Template for the personal Claude Code permission allowlist |
| `.claude/agents/`, `.claude/commands/` | Yes | Subagent profiles and slash-command shortcuts |
| `mcp-fragments/` | Yes | Opt-in MCP server configs (no secrets; loaded per session) |
| `.mcp.json` | **No** | User-specific project MCP config (copied from `.mcp.json.example`) |
| `.vscode/mcp.json` | **No** | User-specific MCP paths |
| `.claude/settings.local.json` | **No** | User-specific permission allowlist |
| `repos/` (except `README.md`) | **No** | Separate git repos, cloned on setup |
| `references/*/` | **No** | Cloned external repos |
| `graphify-out/` | **No** | Locally regenerated knowledge-graph output |
| `.venv/`, `.idea/`, `temp/`, `tmp/`, `.DS_Store` | **No** | Local-only |
| `.env` | **No** | Environment values |
| `.context-budget/` | **No** | Context-budget runtime state (session registrations, hook stamps) |
| `.service-access.local.json` | **No** | Machine-specific credential cache |

The ignore rules the workspace's own scripts depend on — per-user secrets and
the runtime state under `.context-budget/` and `work/*/` — are listed in
`scripts/lib/required-ignores.txt`. `scripts/setup.sh` appends any that the
workspace's `.gitignore` lacks (which happens when the template is merged into
a repo with its own `.gitignore`), and `scripts/check-workspace-structure.sh`
fails until they are present. Only the committed `.gitignore` counts: a rule in
`.git/info/exclude` or a global excludes file protects one machine, not every
clone. A rule also does not untrack a file committed before it — the check
fails on such a file and prints the `git rm --cached` command (setup never
untracks anything itself). Both scripts read the list through
`scripts/lib/required-ignores.sh`. Add a rule to `required-ignores.txt` when a
script starts writing new local state.

`.gitattributes` pins scripts (`*.sh`, `*.py`, `*.mjs`, `scripts/git-hooks/*`)
and the data files they parse (`scripts/lib/*.txt`)
to LF line endings. Without it, a Windows checkout with `core.autocrlf=true`
gives them CRLF, and `#!/usr/bin/env bash\r` fails under WSL. The structure
check fails on any tracked file starting with `#!` that no rule covers — add
a pattern when you add a new kind of script.

---

## Recommended `CONTEXT.md` Sections

Two sections of this template's `CONTEXT.md` are behavioral guidance rather
than workspace *structure*, and every workspace benefits from them: **Agent
Coding Principles** and **Agent Context Discipline**. Their canonical text
lives only in `CONTEXT.md`; copy those two sections from there (or tailor
them) into your own `CONTEXT.md` so every agent session starts with the same
expectations. This doc keeps no copy, so it cannot drift from them.

---

## Bootstrapping Your Own Workspace

The supported way to instantiate this template is cloning it —
`docs/template-usage.md`. If cloning is impossible, the
[Appendix: Agent Bootstrap Instructions](#appendix-agent-bootstrap-instructions-degraded-path)
below scaffolds a minimal workspace from scratch — it lists every file and
symlink to create, the stub header format, and the post-scaffold
verification checks.

After the initial scaffold, iterate by:

- Generating per-repo context docs (`code-structure.md` + `design.md`) for
  each covered repo using a prompt contract under `prompt-library/`.
- Adding domain-specific skills under `skills/` as workflows stabilize.
- Adding `docs/service-access.md` entries as you integrate new external
  services.
- Refreshing repo context docs when repos change significantly.

---

## Appendix: Agent Bootstrap Instructions (degraded path)

> **Prefer cloning — this path is degraded.** The supported way to
> instantiate this template is `docs/template-usage.md` (clone / "Use this
> template"), which arrives with every shipped script, skill, and the
> context-budget machinery intact. The from-scratch scaffold below produces
> stubs instead (`skills/` starts empty, `setup.sh` is a TODO), and its file
> lists deliberately describe that minimal scaffold, not the fuller set the
> template now ships. Use it only when cloning is impossible.

**Follow these steps only if you are an AI agent explicitly asked to
scaffold a new workspace from scratch instead of cloning.** A human invoked
you with something like "set up a dev-ai workspace for project X using this
template, without cloning it." Treat this document as the *specification*
for what you are building.

### Preconditions to confirm with the user

Before creating any files, ask the user for:

1. **Workspace name** — typically `<project>-dev-ai-workspace`.
2. **Workspace location** — absolute path on disk where the workspace
   directory should be created.
3. **Product repos** — name, clone URL, host, default branch, and one-line
   purpose for each. Mark each as **primary** (auto-cloned) or **optional**.
4. **Editor(s) and agent runtime(s)** in use — VS Code, JetBrains, Neovim;
   Claude Code, Codex, Copilot, Gemini. Determines which IDE/agent config
   files to scaffold.
5. **External services** the workspace will integrate with (Jira,
   Confluence, GitHub, Postgres, cloud CLIs, etc.). Determines `.env`
   variables and `service-access.md` entries.
6. **Whether to clone repos now** or only scaffold the registry.

If any answer is unclear, stop and ask — do not guess. Do not invent repo
names or clone URLs.

### Z0 product interview — turn the answers into product-level docs

The preconditions above gather facts; these questions produce the Z0
(product-level) docs. Ask them in the same sitting and write the answers
into the named files — `SPEC.md` and `docs/system-design.md` ship as
fillable templates for exactly this:

1. **What is the product, who uses it, and what must it do?**
   → `SPEC.md` (intent, core requirements, constraints, out of scope).
2. **What are the major components or services, and which repo owns
   each?** → `docs/system-design.md` components table +
   `docs/repos-registry.md`.
3. **How do the components talk** (APIs, queues, shared stores)?
   → `docs/system-design.md` communication section.
4. **How is each component built, run, and debugged locally** — the
   actual entry-point commands? → `docs/system-design.md` entry-points
   table.
5. **Which decisions are already settled, and why?** → `docs/adr/` (the project), `docs/template-adr/` (the workspace machinery)
   (one record per settled decision worth keeping).

The workspace has its Z0 pane when `SPEC.md` and `docs/system-design.md`
no longer contain their `TODO` fill-in markers.

### Execution rules

- **Create empty, instruction-bearing stub files** for everything listed in
  the structure below. Each stub must contain a short header comment
  explaining what the file is for, what to fill in, and a link back to the
  section of this template that describes it (e.g.,
  `See docs/workspace-structure.md → "skills/ — Agent Skills"`).
- **`CONTEXT.md` is *not* a bare stub.** Populate it with a working
  starting skeleton:
  1. Workspace name and one-paragraph purpose (from preconditions).
  2. A "Repository layout" pointer: `repos/` for clones,
     `docs/repos-registry.md` for the canonical registry.
  3. A "Workspace structure" pointer to `docs/workspace-structure.md`.
  4. An empty "Workspace Skills" section with a TODO note.
  5. The two sections named in
     [Recommended `CONTEXT.md` Sections](#recommended-contextmd-sections)
     ("Agent Coding Principles" and "Agent Context Discipline"), copied
     verbatim from this template's `CONTEXT.md` (with no clone, read it on the
     template repository's web page).
     This ensures day-1 agents in the new workspace have real behavioral
     guidance instead of an empty file.
- **Do not fabricate content** for repo context docs or skills beyond the
  stub header. Those require human input or a separate generation pass.
- **Copy this template's contents verbatim** to
  `<workspace-root>/docs/workspace-structure.md`. Do not paraphrase or
  trim. The destination file (named `workspace-structure.md`, *not*
  `workspace-structure-template.md`) becomes the authoritative map for the
  new workspace; the original template can be discarded by the user.
- **Use symlinks** for agent entrypoints (`CLAUDE.md`, `AGENTS.md`,
  `GEMINI.md` → `CONTEXT.md`). Verify each symlink resolves after creation.
- **Make `scripts/setup.sh` and `scripts/check-workspace-structure.sh`
  executable** (`chmod +x`).
- **`skills/` starts empty.** This bootstrap does *not* install any
  generic skills (`handoff`, `diagnosing-bugs`, etc.). Mention in the final
  summary that the user should add skills as separate next steps.
- **`.env.example` gets seeded placeholders.** For each service named in
  preconditions, add a commented placeholder line (e.g., `# DB_HOST=`,
  `# AWS_PROFILE=`, `# ATLASSIAN_USER=`). Do not invent variables for
  services the user didn't name.
- **Do not commit anything.** Initialize the git repo (`git init`) and
  leave staging to the user.
- **Print a summary** at the end listing every file created, every symlink
  established, and the next manual steps the user must take (add skills,
  fill in repo context docs, set up MCP, clone repos if deferred, etc.).

### Files and directories to create

Create the following tree. Files marked **(stub)** should be created with
the header comment described above; files marked **(template copy)** are
copied from this template's content; files marked **(symlink)** are
symlinks; directories are created with a `.gitkeep` if otherwise empty.

```
<workspace-root>/
├── CONTEXT.md                              (populated — see "Execution rules")
├── CLAUDE.md                               (symlink → CONTEXT.md)
├── AGENTS.md                               (symlink → CONTEXT.md)
├── GEMINI.md                               (symlink → CONTEXT.md)
├── .gitattributes                          (working file — copy the template's)
├── .gitignore                              (working file — see content below)
├── .env.example                            (stub with seeded service placeholders)
├── README.md                               (stub — one-line pitch + pointer to CONTEXT.md)
│
├── docs/
│   ├── workspace-structure.md              (template copy — this file)
│   ├── workspace-setup.md                  (stub)
│   ├── repos-registry.md                   (stub — pre-populate with repos from preconditions)
│   ├── system-design.md                    (stub)
│   ├── operational-knowledge.md            (stub)
│   ├── service-access.md                   (stub — one section per service from preconditions)
│   ├── mcp-setup.md                        (stub, only if MCP is in use)
│   └── repo-context/
│       ├── README.md                       (stub — index of covered repos)
│       └── <repo>/                         (one folder per covered repo)
│           ├── code-structure.md           (stub)
│           └── design.md                   (stub)
│
├── skills/
│   └── .gitkeep                            (skills are added later by the user)
│
├── work/
│   └── .gitkeep
│
├── prompt-library/
│   └── .gitkeep
│
├── references/
│   └── README.md                           (stub — registry of external repos; keeps dir tracked)
│
├── repos/
│   └── README.md                           (symlink → ../docs/repos-registry.md)
│
└── scripts/
    ├── setup.sh                            (stub, executable)
    ├── check-workspace-structure.sh        (stub, executable)
    └── check-service-access.sh             (stub, executable; only if services exist)
```

Add editor/agent-specific scaffolding **only** for tools the user named in
preconditions:

```
.vscode/
├── settings.json                           (stub — shared IDE settings)
├── mcp.json.example                        (stub — MCP server template)
└── (mcp.json is user-specific, do NOT create)

.claude/
├── settings.json                           (stub — tracked, shared hook/permission wiring)
└── (settings.local.json is user-specific, do NOT create; mention in README)

<Project>.code-workspace                    (stub — multi-root workspace, only if VS Code)
```

### Stub header template

Every stub file must begin with a comment block in the file's native
comment syntax. Example for Markdown:

```markdown
<!--
File: <path-from-workspace-root>
Purpose: <one-line description>
Fill in: <what the human or a follow-up agent should put here>
See: docs/workspace-structure.md → "<section name>"
-->
```

For shell scripts:

```bash
#!/usr/bin/env bash
# File: scripts/setup.sh
# Purpose: Bootstrap the workspace (create .env, symlinks, optional repo clones).
# Fill in: implementation. Must support --clone-repos flag.
# See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
set -euo pipefail

echo "TODO: implement workspace setup" >&2
exit 1
```

For `.gitignore`, write a working file (not a stub) with at minimum:

```gitignore
# Cloned product repos (registry symlink kept)
repos/*
!repos/README.md

# Cloned external references
references/*
!references/README.md

# Environment and credentials
.env
.service-access.local.json

# User-specific agent / IDE config
.vscode/mcp.json
.claude/settings.local.json

# Scratch
temp/
tmp/

# OS cruft
.DS_Store

# Stack-specific — include only the entries that apply to your workspace
# .venv/           # Python virtualenv
# node_modules/    # Node deps
# .idea/           # JetBrains IDE files
```

### Post-scaffold verification

After creating everything, run these checks and report results:

1. Every symlink resolves (`readlink` each one; the targets exist).
2. Every script in `scripts/` is executable (`test -x`).
3. `git status` shows every scaffolded file as untracked, `repos/README.md`
   appears tracked (it's a symlink to a tracked target), and no scaffolded
   file is unexpectedly ignored. Confirm with
   `git check-ignore -v <path>` for any file you're unsure about.
4. The `.gitignore` correctly excludes `repos/*` while keeping
   `repos/README.md` visible to git (`git check-ignore -v repos/README.md`
   returns nothing).

If any check fails, fix it before declaring the bootstrap complete.

