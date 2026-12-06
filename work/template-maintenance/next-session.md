# Catchup prompt — template-maintenance (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Provenance lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<<

**Mission.** None queued. Ask the user what to pick up. Open cards:
**L97** belongs to `work/workspace-board/`, so don't work on it here. **L105**
(`test-jev.sh` stub start) needs action only when it goes red again, starting
from its `did not start: …` line.

**No human in the loop:** do not pick new work; run `checkpoint` and stop.

## Read these, in order

1. `work/template-maintenance/handoff.md` — top block only.

## Do NOT reload

- L97 design: the user's answers are in workspace-board's inbox
  (`20261126T153129Z-c8ccc5eb-9c96`).
- M52 (checkpoint stop door): fixed in `96aaa0b`, card in the archive.

## State snapshot

- Matt Pocock skills pinned at `70c7fbb` (s30). Main checkout is often on another item's branch; do template-maintenance work in a worktree on `main`.

## First actions

1. `scripts/context-budget.sh register --project template-maintenance`
2. Ask the user for the next card or task.
