---
id: 01-status-lines
title: Ticket 01 — Status lines exist in every item README
status: todo
kind: work
wave: 1
blocked_by: []
sessions: []
---

## Goal

Ticket: issues/01-status-lines.md
Spec: S3, S15

Each `work/<item>/README.md` carries a `**Status:** …` line holding the status its row in the `work/README.md` table shows today, and the `create-work-item` README template writes `**Status:**` and `Created by:` lines for new items. After this, an item's status has a home the board can read.

## Acceptance

- [ ] Every item with a row in the `work/README.md` table has a `**Status:**` line with that row's status text, verbatim
- [ ] Items without a row are listed in the ticket comment, not invented
- [ ] `skills/create-work-item/SKILL.md` template includes `**Status:**` and `Created by:` (free session or `work/<parent>`, with why)
- [ ] The hand table stays as is (ticket 06 regenerates it)

## Log
