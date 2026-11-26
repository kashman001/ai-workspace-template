---
id: 04-plan-column
title: Ticket 03 — Plan column
status: todo
kind: work
wave: 2
blocked_by: [02-board-tracer]
sessions: []
---

## Goal

Ticket: issues/03-plan-column.md
Spec: S6

Each row shows the bound or single open plan with wave, done/total and blocked counts, `closed` when every plan is closed, `—` when there is none or only legacy single-file plans, using `plan.sh`'s JSON forms.

## Acceptance

- [ ] Fixture: open plan, closed plan, legacy `plans/*.md`, no plans — each renders as specified, terminal and `--json`
- [ ] A plan that fails to load shows an error marker in its row and the other rows still print

## Log
