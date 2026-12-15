# Catchup prompt — harness-audit-scripts

> **This file is the LAUNCHER.** It looks forward only and is REPLACED at each rollover.
> History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Done. The harness audit of `scripts/` is complete in `audit/harness.md`. Report only: no harness code was changed.

## >>> START HERE <<< — First actions (only if the user asks for follow-up)

1. Apply a proposed hunk only on explicit request, one at a time, each with the test the report names (F2: two prompt cases in `scripts/tests/test-launch-next-session.sh`; F8: a bare re-register case in `scripts/tests/test-context-budget-registry.sh`).
2. F8's confidence depends on the SessionStart matcher in `.claude/settings.json`, which was not read. Read it if the user allows.
3. Commit `audit/harness.md` together with this work item when the user asks.

## State snapshot

- Branch `work/docs-prompt-audit`. Uncommitted: `audit/harness.md` and this work item, along with other unrelated items. No processes running.
