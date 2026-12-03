---
id: 15-stage2-decisions
title: Ticket 09 — Decide: queue drain trigger and loop-worktree lifetime
status: todo
kind: hitl
wave: 6
blocked_by: [13-reconcile-w5]
sessions: []
---

## Goal

Ticket: issues/09-stage2-decisions.md
Spec: S24 (open question), S17

Kind: hitl decision, with the user, after stage 1 has been used. Settle: what starts the next queued loop when one ends (a hook at loop exit vs a foreground `board.sh run` scheduler) and how that loop gets a terminal; whether a stopped or paused loop's worktree is kept or removed; anything stage-1 use taught. Record Tier-2 notes and update the spec's Further Notes and tickets 10–13.

## Acceptance

- [ ] User answered each question (one at a time)
- [ ] decisions.md notes written; spec updated; ticket 10–13 bodies amended if needed

## Log
