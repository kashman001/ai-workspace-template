---
id: 17-start-worktree
title: Ticket 10 — board.sh start runs a loop in its own worktree
status: todo
kind: work
wave: 7
blocked_by: [15-stage2-decisions]
sessions: []
---

## Goal

Ticket: issues/10-start-worktree.md
Spec: S17, S18, S26

`board.sh start <item>` creates or refreshes `.worktrees/loop-<item>/` on branch `loop/<item>` and starts `session-loop.sh <item>` there; `session-state.json`, the context-budget registry and the inbox resolve to the main checkout. Refuses when the item's loop is already live anywhere or its worktree has uncommitted changes.

## Acceptance

- [ ] Test with a stub runtime and real temp git worktrees: the started loop's record lands in the main checkout's `work/<item>/`
- [ ] Board shows loop `y` for it
- [ ] Both refusals tested, each with a reason code

## Log
