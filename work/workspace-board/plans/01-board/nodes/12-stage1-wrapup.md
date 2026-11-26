---
id: 12-stage1-wrapup
title: Ticket 08 — Stage 1 wrap-up: skills, docs, L97
status: todo
kind: work
wave: 5
blocked_by: [08-needs-me, 05-provenance, 06-write-readme, 10-html]
sessions: []
---

## Goal

Ticket: issues/08-stage1-wrapup.md
Spec: S16

`checkpoint` and `session-rollover` update the item's `**Status:**` line instead of the `work/README.md` row (and may run `--write-readme`). `board.sh` is documented and wired into `run-checks.sh`. L97 gets a `Fixed:` note pointing here, and a new backlog card records the separate "something died" check for open (crashed) dispatches.

## Acceptance

- [ ] Skill edits follow `writing-for-agents`; skill-description check passes
- [ ] `run-checks.sh --fast` runs `test-board.sh` green
- [ ] L97 moved to the archive with `Fixed:`; new card added per the backlog's rules
- [ ] CONTEXT.md / docs index mention `board.sh` in one line each

## Log
