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

**Always read first:**

1. `docs/work-directory-conventions.md` — the file roles and write discipline.

**Read on demand:**

1. `skills/session-rollover/SKILL.md` — how the launcher and ledger are
   maintained (and rolled over) across sessions.
2. `skills/decision-log/SKILL.md` — only if the project will keep a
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

2. **Create the directory and the three backbone files** below. Substitute
   `<project>`, a one-line description, the governing skill(s), and the first
   objective. Use the canonical names `next-session.md` (launcher) and
   `handoff.md` (ledger).

3. **README.md** (project identity — durable, changes rarely):

   ```markdown
   # <Project> — <one-line what-it-is>

   **Status:** Scaffolded — <first objective>

   Created by: <free session | `work/<parent>`> — <why this item exists>

   Governing skill(s): `<skill>` (or none).

   **Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
   (session ledger, top block).

   ## What this is

   <2–4 sentences: goal, scope, why it exists.>

   ## Success criteria

   <!-- Required when the effort has no spec.md; delete if spec.md exists. -->

   <How we'll know this effort is done — verifiable, not "make it work".>

   ## Files

   - `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
   - `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
     to `handoff-archive.md` when it exceeds the two most recent sessions.
   - <other project files, added as they appear.>
   ```

4. **next-session.md** (launcher — starts nearly empty, forward-only):

   ```markdown
   # Catchup prompt — <Project> (paste into a new agent session)

   We're resuming <project>. Works in any runtime (Claude Code, Codex, Gemini,
   OpenCode) — all read `CONTEXT.md` via their entrypoint.

   > **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
   > at each rollover: it holds what to do next, still-binding constraints, and
   > pointers — never session history. Past-tense provenance lives in
   > `handoff.md` (the append-only ledger). Convention:
   > docs/work-directory-conventions.md.

   ## >>> START HERE <<<

   <The current objective and the concrete next actions (a short numbered todo).>

   ## Constraints already decided (do not re-litigate)

   <One-liners + pointers, added as decisions are made.>

   ## Read these first, in order

   1. `work/<project>/README.md`
   2. `work/<project>/handoff.md` (top block)
   ```

   **Plan markers — only when asked** (`--plan` among the arguments, or the
   user says the effort will run a plan per `docs/plans.md`); the default
   scaffold carries none, plans stay opt-in. Append to `next-session.md`:

   ```markdown
   ## Position

   <!-- plan:begin position -->
   <!-- plan:end position -->
   ```

   `scripts/plan.sh sync` renders the plan's position and frontier between
   the markers and refuses a launcher without them.

5. **handoff.md** (ledger — purpose header + first block):

   ```markdown
   <!--
   PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
   TOP. Each "# Session Handoff" block records what happened in one session.
   Read the TOP block only; older blocks are in handoff-archive.md. Forward
   "what to do next" belongs in next-session.md, NOT here.
   Convention: docs/work-directory-conventions.md.
   -->

   # Session Handoff — <date> (session 1: <one-line summary>)

   <What got done, current state, immediate next step.>
   ```

6. **Optional files** — create only if the project needs them now (full layout:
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

7. **Register the project.** Run `scripts/board.sh --write-readme`: it
   regenerates the status table in `work/README.md` from every item's README
   (H1 purpose + `**Status:**` line). Never hand-edit a row — the next
   regeneration overwrites it. Without this the index goes stale the moment
   the project exists.

8. **Do not** add the project's internal files to any global workspace file
   (`CONTEXT.md`, `docs/workspace-structure.md`). Those may name the directory as
   a location pointer only.

## Common rationalizations

Each of these has cost a work item in this workspace.

| Rationalization | Reality |
|---|---|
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
