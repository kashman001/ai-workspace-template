---
id: 02-board-tracer
title: Ticket 02 — Board tracer bullet: item, status, owner, loop
status: doing
kind: work
wave: 1
blocked_by: []
sessions: [3]
---

## Goal

Ticket: issues/02-board-tracer.md
Spec: S1, S2, S4, S5, S11, S14

`scripts/board.sh` prints one row per work item directory with status (from the `**Status:**` line, `—` if missing), live owner (runtime + seq, or `none`) and loop `y`/`n`; `board.sh --json` gives the same rows per the spec's row model (later fields null). Liveness uses session-lib's `session_owner_live` and supervisor check, never the recorded pid alone. It writes nothing.

## Acceptance

- [ ] `scripts/tests/test-board.sh` builds a fixture workspace: live owner, dead owner, stale supervisor pid, no session record, missing Status line — seen to fail before `board.sh` exists
- [ ] Stale supervisor pid shows loop `n`; dead owner shows `none`
- [ ] `--json` validates with `jq` and matches the terminal rows
- [ ] Running it leaves the fixture's files byte-identical (S14)

## Log
- s3 · started, tier standard
