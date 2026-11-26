# Catchup prompt — Concurrent Sessions (paste into a new agent session)

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover. Convention: docs/work-directory-conventions.md.

## Mission

None — the item is **closed** (s8, 2026-11-26). The spec (S1–S12) is
implemented and the live helper trial passed. See `handoff.md` top block.

## First actions (START HERE)

1. `scripts/context-budget.sh register --project concurrent-sessions`.
2. Run `scripts/inbox.sh list --project concurrent-sessions`; handle every
   pending entry (a pending `steer` overrides this launcher). Close each with
   `inbox.sh done|decline` and name it in the ledger's `Inbox:` line.
3. Nothing else is queued here. Follow-ups live elsewhere: backlog M52
   (`checkpoint` skips `context-budget.sh close`), L105 (`test-jev.sh` stub
   timeout), L97 (revisit now R1 is settled), and `work/workspace-board/`.

## Constraints already decided (do not re-litigate)

- Everything in `decisions.md`, and the deviations in each ticket's `## Comments`.
- Don't push; merging/pushing `main` is the user's call.
