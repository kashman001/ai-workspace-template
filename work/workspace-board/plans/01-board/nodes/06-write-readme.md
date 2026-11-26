---
id: 06-write-readme
title: Ticket 06 — --write-readme regenerates the work/README.md table
status: done
kind: work
wave: 2
blocked_by: [01-status-lines, 02-board-tracer]
sessions: [3]
---

## Goal

Ticket: issues/06-write-readme.md
Spec: S12

`board.sh --write-readme` rewrites only a marked block in `work/README.md` with a table of item, one-line purpose and status from each item README. The preamble stays hand-written; live columns stay out.

## Acceptance

- [x] Begin/end markers added around the current table; content outside them untouched (fixture diff)
- [x] Idempotent: a second run produces no diff
- [x] On the real workspace the regenerated table loses no item listed in the hand table today
- [x] Local-only (gitignored) items stay excluded, as the preamble promises

## Log
- s3 · started, tier standard

- s3: `--write-readme` splices between `<!-- board:begin items -->`/`<!-- board:end items -->` (markers added to work/README.md); exits 1 writing nothing if a marker is missing; git-ignored items skipped. Seen to fail 10; then 62/0 (bash 3.2). Real workspace: regeneration keeps all 25 rows, drops learn-agentic-workflows, idempotent; NOT applied — it reorders alphabetically and replaces every hand purpose with the README H1 subtitle (context-decay, template-maintenance have none → long paragraph). Cutover left for node 12.
- s3 · done
