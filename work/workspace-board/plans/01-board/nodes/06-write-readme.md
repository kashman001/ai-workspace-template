---
id: 06-write-readme
title: Ticket 06 — --write-readme regenerates the work/README.md table
status: todo
kind: work
wave: 2
blocked_by: [01-status-lines, 02-board-tracer]
sessions: []
---

## Goal

Ticket: issues/06-write-readme.md
Spec: S12

`board.sh --write-readme` rewrites only a marked block in `work/README.md` with a table of item, one-line purpose and status from each item README. The preamble stays hand-written; live columns stay out.

## Acceptance

- [ ] Begin/end markers added around the current table; content outside them untouched (fixture diff)
- [ ] Idempotent: a second run produces no diff
- [ ] On the real workspace the regenerated table loses no item listed in the hand table today
- [ ] Local-only (gitignored) items stay excluded, as the preamble promises

## Log
