# Machine-switch sync — warn when a checkout is stale or unpushed at a laptop↔desktop switch

**Status:** Built and tested on `feat/machine-switch-sync` — final review and landing remain

Created by: free session — one person moves work items between machines; work/<item>/ stays one shared copy carried by git, so the switch needs a guard.

Governing skill(s): `superpowers:executing-plans` (Final Review), then `superpowers:finishing-a-development-branch`.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

`scripts/sync-check.sh` warns at session start (via `context-budget.sh register`) when
the checkout is behind/ahead/diverged from origin or `work/` is uncommitted, and the
stop doors (`checkpoint`, `session-rollover`) remind the user to push. Sessions never
push. Spec and plan live on the branch (paths in `next-session.md`).

## Success criteria

- Fresh-reviewer whole-branch review done; every Critical/Important finding fixed test-first.
- Full macOS + Linux suites green (pre-existing `check-dependencies.sh` failure named, not hidden).
- Branch ready to land; the user decides push/merge.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
