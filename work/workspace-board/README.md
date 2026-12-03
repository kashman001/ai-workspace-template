# Workspace Board — one view of every work item, its session and what needs you

**Status:** Active — stage 1 board shipped (board.sh); stage 2 waits on the node-15 decisions

Governing skill(s): `to-spec`, `plans`.

Created by: `work/concurrent-sessions` session 2 — split out cross-item
tracking from the concurrency question.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

Tracking and orchestration across work items. Today the pieces are scattered:
`work/README.md` is a hand-kept table, `scripts/plan.sh plans` prints plan
status per item, and `scripts/fleet.sh` only covers one parent's subagents.
Nothing shows, in one place, which items have a live session, a running loop,
or something waiting on the user. This item builds that view, and absorbs
backlog card L97 ("needs me" view across hitl nodes, BLOCKED returns and open
dispatches).

- **Stage 1 (this item):** one read-only command that lists every work item
  with its status, live owner, loop running or not, bound plan and position,
  and what is waiting on the user. May generate the `work/README.md` table
  instead of hand edits.
- **Stage 2 (decided in scope, after stage 1 is in use):** start, stop and
  pause (after the current session) loops across items, with a cap and a
  queue — at most 4 loops at once by default, the rest started in the user's
  chosen order. Needs a worktree per loop (or a commit lock) first, since
  loops share one checkout (`decisions.md`, 2026-11-15).

- **Creation and provenance:** a creating session only scaffolds and records
  `Created by:` (free session or `work/<parent>`); a session owning another
  item never owns the new one. The board shows parent/child links and
  "created, not started" (`decisions.md`, 2026-11-15).

**Out of scope:** changing the one-owner / one-loop-per-item rule
(`work/concurrent-sessions/decisions.md`, 2026-11-15); an external tracker; a
UI beyond terminal or static HTML output.

**Depends on:** `work/concurrent-sessions/` — its helper-role definition
decides what a row shows for non-loop sessions. Stage 1 reads only existing
files, so it can proceed in parallel once that rule is settled.

## Success criteria

See `spec.md` (S1–S26). Plan: `plans/01-board`.

- One command prints a row per work item with: status, live owner session (or
  none), loop running (y/n), bound plan + position, and "needs me" items
  (hitl frontier nodes, BLOCKED returns, open dispatches).
- Its output is checked against real `work/*` state in a test fixture, and is
  seen to change when a loop starts/stops or a hitl node appears.
- L97 is resolved in the backlog with a `Fixed:` note pointing here.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `decisions.md` — Tier-2 decision notes.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
