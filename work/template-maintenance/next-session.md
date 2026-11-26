# Catchup prompt — template-maintenance (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Provenance lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<<

**Mission.** **L97** — one "needs me" view across hitl nodes, BLOCKED returns
and open dispatches (user-chosen, s28; unblocked now that
`work/concurrent-sessions/` is closed). Start with `grill-with-docs`. Also
open: **L105**
(`test-jev.sh` stub start; not reproducible, now self-reporting — act only
when it goes red again, from its `did not start: …` line). Ask the user.

**No human in the loop:** do not pick new work; run `checkpoint` and stop
with the question open.

## Read these, in order

1. `work/template-maintenance/handoff.md` — top block only.

## Do NOT reload

- M52 (checkpoint stop door): fixed in `96aaa0b`, card in the archive.
- Vendored-skill refresh (s27): `skill-packs-analysis.md` → "Refresh
  evaluation (2026-11-07)". Keep `skills/code-review/workspace.patch`.

## State snapshot

- Branch `main`; local commits ahead of origin, not pushed (push is the
  user's call).

## First actions

1. `scripts/context-budget.sh register --project template-maintenance`
2. Read the L97 card (`grep -n L97 docs/template-workspace-backlog.html`), then
   run `grill-with-docs` on it with the user.
