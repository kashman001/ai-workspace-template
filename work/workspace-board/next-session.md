# Catchup prompt — Workspace Board (paste into a new agent session)

We're resuming workspace-board. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

Objective: an interactive design session that ends in a spec, tickets and a
plan, so this item can run under `scripts/session-loop.sh workspace-board`.

1. `scripts/context-budget.sh register --project workspace-board` (skip if
   the SessionStart hook already bound this item).
2. Check `work/concurrent-sessions/` first: if its helper-role decision is not
   settled, tell the user and stop — the board's rows depend on it.
3. Inventory the sources the board would read (re-read each before relying on
   it): `work/*/session-state.json`, `work/*/plans/`, `scripts/plan.sh plans`,
   `scripts/fleet.sh dispatch-list` (does it span items?), `work/README.md`,
   backlog card L97 (`docs/template-workspace-backlog.html`, grep `L97`).
4. Ask the user, one question at a time: which columns matter; output format
   (terminal, static HTML, regenerate `work/README.md`); how concurrent
   loops avoid sharing one git checkout (worktree per loop vs commit lock).
5. `/to-spec` → `/to-tickets` → `/plan` (creates the plan and the position
   block below). Then the user can start the loop.

## Constraints already decided (do not re-litigate)

- One session loop per work item; helpers own nothing
  (`work/concurrent-sessions/decisions.md`, 2026-11-15). The board shows at
  most one loop per item.
- Stage 1 is read-only — it never writes another item's files.
- Scope includes stage 2: start / stop / pause-after-session, cap-and-queue,
  default cap 4 (`decisions.md`, 2026-11-15).

## Read these first, in order

1. `work/workspace-board/README.md`
2. `work/workspace-board/handoff.md` (top block)
3. `work/concurrent-sessions/decisions.md`

## Position

<!-- plan:begin position -->
<!-- plan:end position -->
