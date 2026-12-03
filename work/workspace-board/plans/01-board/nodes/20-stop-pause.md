---
id: 20-stop-pause
title: Ticket 12 — board.sh stop and pause
status: todo
kind: work
wave: 8
blocked_by: [17-start-worktree]
sessions: []
---

## Goal

Ticket: issues/12-stop-pause.md
Spec: S20, S21

`board.sh stop <item>` ends the loop now (TERM to the supervisor, which kills the child). `board.sh pause <item>` sets a flag `session-loop.sh` reads between children, ending the chain after the current session with a new verdict.

## Acceptance

- [ ] `test-session-loop.sh` covers the pause flag and new verdict; existing tests stay green
- [ ] Stop: loop column flips to `n`; the chain is not marked as a verdict
- [ ] Pause never interrupts a running child (stub child outlives the flag)

## Log
