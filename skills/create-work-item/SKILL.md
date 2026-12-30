---
name: create-work-item
description: >
  Scaffold a new developer-scoped project directory under work/ that follows the
  work-directory conventions (README + launcher next-session.md + ledger
  handoff.md). Use when starting a new piece of multi-session work, when the user
  says "create a work item / work directory / project", or before beginning work
  that will span more than one session and needs a launcher + ledger. For
  single-file or one-shot tasks, do not create a work directory.
disable-model-invocation: true
---

## Purpose

Create a `work/<project-name>/` directory pre-wired with the standard backbone
files (README, launcher, ledger) so multi-session work starts consistent and
stays context-cheap. This skill owns the scaffolding procedure; the durable
definition of each file's role lives in `docs/work-directory-conventions.md`.

Do **not** use this for trivial single-step tasks — those need no work
directory. Use it when work will span multiple sessions or needs persistent,
agent-neutral state on disk.

## Required Reads

None before scaffolding — the script and its templates carry the format.

**Read on demand:**

1. `docs/work-directory-conventions.md` — the file roles and write discipline,
   when filling the files goes beyond the template text.
2. `skills/session-rollover/SKILL.md` — how the launcher and ledger are
   maintained (and rolled over) across sessions.
3. `skills/decision-log/SKILL.md` — only if the project will keep a
   `decisions.md` / ADRs.

## Procedure

1. **Confirm scope and name.** Pick a hyphenated directory name
   (`work/<project-name>/`). Ask the user for the governing skill(s) if any
   workflow skill applies; use `—` if none.

   **Ask whether the effort needs a spec.** Rule of thumb: a spec is required
   when success criteria can't fit the README's one-line goal — multi-feature
   work, user-facing behaviour, anything where "done" is genuinely debatable.
   Ops-flavoured efforts skip it. An external tracker ticket (JIRA, GitHub
   issue) with real acceptance criteria can *be* the spec of record. Skeleton
   and full rules: `docs/agents/issue-tracker.md` → "Spec conventions".
   **If no spec: the README's `## Success criteria` section is required.**

2. **Scaffold with the script** — never hand-write the three files:

   ```bash
   scripts/new-work-item.sh <project-name> --purpose "<one line>"   # add --plan if asked
   ```

   It copies the backbone templates in `skills/create-work-item/templates/` —
   `README.md` (identity), `next-session.md` (launcher), `handoff.md` (ledger) —
   into `work/<project-name>/`, fills in the name, purpose and today's date, and
   registers the item with `scripts/board.sh --write-readme`. The templates are
   the single copy: change a template there, not in a scaffolded item. They carry
   what the pre-commit hook checks (the ledger's `PURPOSE` comment and
   `# Session Handoff` heading, the launcher's `## >>> START HERE <<<`).

   **Plan markers — only when asked** (`--plan` among the arguments, or the
   user says the effort will run a plan per `docs/plans.md`); the default
   scaffold carries none, plans stay opt-in. `--plan` appends
   `templates/plan-position.md` to the launcher; `scripts/plan.sh sync` renders
   the plan's position and frontier between its markers and refuses a launcher
   without them.

3. **Fill in the remaining `<placeholders>`** the script leaves:
   - `README.md` — the `**Status:**` first objective, the `Created by:` line,
     the governing skill(s), "What this is", and `## Success criteria` (required
     when there is no spec; delete the section if `spec.md` exists).
   - `next-session.md` — START HERE: the current objective and a short numbered
     todo, each command written in full.
   - `handoff.md` — the session-1 block body (and its heading summary).

   Then run `scripts/board.sh --write-readme` again so the index picks up the
   status. Never hand-edit a row in `work/README.md` — the next regeneration
   overwrites it.

4. **Optional files** — create only if the project needs them now (full layout:
   `docs/work-directory-conventions.md`):
   - `STATUS.md` — shareable status snapshot.
   - `glossary.md` — project-scoped terms.
   - `decisions.md` / `docs/adr/*` — per `skills/decision-log/SKILL.md`.
   - `spec.md` — required per the rule in step 1; skeleton:
     `docs/agents/issue-tracker.md` → "Spec conventions".
   - `verification.md` — test plan + evidence behind "done"; skeleton:
     `docs/work-directory-conventions.md` → "Verification evidence".
   - `map.md` + `issues/NN-<slug>.md` — for a wayfinder or tracker-backed
     effort, per `docs/agents/issue-tracker.md` → "Wayfinding operations".

5. **Do not** add the project's internal files to any global workspace file
   (`CONTEXT.md`, `docs/workspace-structure.md`). Those may name the directory as
   a location pointer only.

## Common rationalizations

Each of these has cost a work item in this workspace.

| Rationalization | Reality |
|---|---|
| "Hand-writing the three files is quicker than the script" | A session that did it had its commit refused twice by the pre-commit hook: no `PURPOSE` comment or `# Session Handoff` heading in the ledger, no START HERE in the launcher. The script is one command and gets them right. |
| "A folder with a few notes is enough for now" | One item started that way. When the convention arrived it needed a README and purpose headers, and its ledger had to be rebuilt, with one session's block recovered from git history. Create all three backbone files now. |
| "Any heading will do for the first ledger block" | Scripts read the session number from the `# Session Handoff` heading. A `— sNNN` heading made the launcher skip its lineage check without saying so. Copy the template heading. |
| "This item is only for me, so I'll gitignore it" | A background session writes in a git worktree, which holds tracked files only. One local-only item lost each background session's output unless its owner copied it back by hand. |

## Verification

- `ls work/<project>/README.md work/<project>/next-session.md work/<project>/handoff.md`
  — all three exist.
- `head -1 work/<project>/handoff.md` prints the `<!--` purpose-header line;
  `grep -c '^# Session Handoff' work/<project>/handoff.md` returns 1.
- `work/README.md` has a row for the project (after `scripts/board.sh --write-readme`).
- `grep -c '^\*\*Status:\*\* ' work/<project>/README.md` returns 1, and the
  README has a `Created by:` line (`scripts/board.sh` reads both).
- The launcher's START HERE names a concrete first action (read it back).
