---
id: 08-needs-me
title: Ticket 04 — Needs me, inbox column, --needs-me and sort
status: done
kind: work
wave: 3
blocked_by: [04-plan-column]
sessions: [3]
---

## Goal

Ticket: issues/04-needs-me.md
Spec: S7, S7a, S8, S9

The needs-me column counts exactly: hitl frontier nodes, unresumed interactive pauses (last launch `mode: interactive`, no live owner, no live supervisor, chain not closed) and BLOCKED / NEEDS_CONTEXT dispatch returns. A separate inbox column shows the pending inbox count. `board.sh --needs-me` lists each entry with a pointer; rows needing the user sort first, then live loops.

## Acceptance

- [x] Fixture covers each source; an open dispatch and a pending inbox entry do NOT count toward needs-me
- [x] `--needs-me` prints node path / record path / item for each entry
- [x] Fixture shows the column change when a hitl node appears or the pause is resumed
- [x] Sort order verified in terminal and `--json`

## Log
- s3 · started, tier standard

- s3: NEEDS ME + INBOX columns; `--json` fills `needs_me`/`inbox`; `--needs-me` prints `<item> <kind> <pointer>`. Sources: hitl nodes from `plan.sh frontier --json` over every open plan; pause = `.launch.mode == interactive`, chain not closed, no live owner/supervisor; `fleet.sh dispatch-list` BLOCKED/NEEDS_CONTEXT last-gen (text lines — fleet.sh has no --json). Inbox = `inbox/*.md`. Sort needs-me → live loop → rest (table, --json, --needs-me; --write-readme stays alphabetical). Seen to fail 35 (49 pass); now 84/0 on bash and /bin/bash. Real workspace: nothing needs me, git status unchanged.
- s3 · done
