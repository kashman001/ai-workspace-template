---
id: 22-cap-queue
title: Ticket 13 — Cap and queue
status: todo
kind: work
wave: 9
blocked_by: [17-start-worktree, 20-stop-pause]
sessions: []
---

## Goal

Ticket: issues/13-cap-queue.md
Spec: S22, S23, S24

At most N loops run at once (default 4; `board.sh cap <N>`). `start` beyond the cap queues the item; `board.sh queue` shows and reorders the queue; when a loop ends the next queued item starts, by the mechanism ticket 09 chose. State is machine-local and gitignored.

## Acceptance

- [ ] Test: cap 2, start 3 → third queued; ending one starts the third
- [ ] Reorder changes which starts next
- [ ] Queue state file is gitignored

## Log
