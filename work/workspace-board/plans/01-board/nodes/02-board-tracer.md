---
id: 02-board-tracer
title: Ticket 02 — Board tracer bullet: item, status, owner, loop
status: done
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

- [x] `scripts/tests/test-board.sh` builds a fixture workspace: live owner, dead owner, stale supervisor pid, no session record, missing Status line — seen to fail before `board.sh` exists
- [x] Stale supervisor pid shows loop `n`; dead owner shows `none`
- [x] `--json` validates with `jq` and matches the terminal rows
- [x] Running it leaves the fixture's files byte-identical (S14)

## Log
- s3 · started, tier standard

- s3: `scripts/board.sh` (table + `--json`) and `scripts/tests/test-board.sh` (6-item fixture: live, dead, stale supervisor, recycled pid, no record, missing/mid-line Status). Seen to fail first (2 passed, 22 failed); now 24/0 under bash and /bin/bash 3.2. Supervisor liveness passes the `{pid,pid_start}` block through `session_owner_live` (session-lib has no supervisor helper; `supervisor_live` lives unsourceable in session-loop.sh). Choices: column order ITEM LOOP OWNER STATUS (long status last); `owner`/`loop` null when no block, `{live:false,…}` when a dead block exists. Item names >24 chars misalign — tidy when columns grow (node 04/08).
- s3 · done
