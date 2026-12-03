---
id: 19-worktree-columns
title: Ticket 11 — Worktree-aware plan, branch and ahead-of-main
status: todo
kind: work
wave: 8
blocked_by: [17-start-worktree]
sessions: []
---

## Goal

Ticket: issues/11-worktree-columns.md
Spec: S19, S25

While a loop runs in a worktree, the plan column reads the plan from that worktree, and the row shows the branch and how many commits it is ahead of `main`.

## Acceptance

- [ ] Fixture: a node marked done in the worktree shows in the board before any merge
- [ ] Ahead count matches `git rev-list --count main..loop/<item>`

## Log
