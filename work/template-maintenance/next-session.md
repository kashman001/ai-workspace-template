# Catchup prompt — template-maintenance (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Provenance lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<<

**Mission.** None queued. The only open backlog card is **L97** (one "needs me"
view), deferred until `work/concurrent-sessions/` settles R1. The user's next
stop is `work/concurrent-sessions/`, not this item. Ask the user what's next.

**No human in the loop:** do not pick new work; run `checkpoint` and stop
with the question open.

## Read these, in order

1. `work/template-maintenance/handoff.md` — top block only.

## Do NOT reload

- Vendored-skill refresh (s27): recorded in `skill-packs-analysis.md` →
  "Refresh evaluation (2026-11-07)". Keep `skills/code-review/workspace.patch`
  (#1242 declined upstream).
- Origin PRs #67/#68: integrated and recorded in the backlog (s28).

## State snapshot

- Branch `main`, clean; origin at `affaf57` plus this checkpoint commit, not
  pushed (push is the user's call).

## First actions

1. `scripts/context-budget.sh register --project template-maintenance`
2. Ask the user what's next (L97 once R1 settles, or new work).
