---
id: 05-provenance
title: Ticket 05 — Created-not-started and parent link
status: todo
kind: work
wave: 2
blocked_by: [01-status-lines, 02-board-tracer]
sessions: []
---

## Goal

Ticket: issues/05-provenance.md
Spec: S10

Items with no session record or seq 0 show `created, not started`; the parent from the README's `Created by:` line shows in the row and `--json` (`created_by`).

## Acceptance

- [ ] Fixture: unstarted item, item with `Created by: work/<parent>`, item with no line
- [ ] Matches the template wording from ticket 01

## Log
