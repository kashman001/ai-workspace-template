---
id: 01-status-lines
title: Ticket 01 — Status lines exist in every item README
status: done
kind: work
wave: 1
blocked_by: []
sessions: [3]
---

## Goal

Ticket: issues/01-status-lines.md
Spec: S3, S15

Each `work/<item>/README.md` carries a `**Status:** …` line holding the status its row in the `work/README.md` table shows today, and the `create-work-item` README template writes `**Status:**` and `Created by:` lines for new items. After this, an item's status has a home the board can read.

## Acceptance

- [x] Every item with a row in the `work/README.md` table has a `**Status:**` line with that row's status text, verbatim
- [x] Items without a row are listed in the ticket comment, not invented
- [x] `skills/create-work-item/SKILL.md` template includes `**Status:**` and `Created by:` (free session or `work/<parent>`, with why)
- [x] The hand table stays as is (ticket 06 regenerates it)

## Log
- s3 · started, tier standard

- s3: Inserted `**Status:** <row text>` (verbatim from the `work/README.md` table) after the H1 of all 25 tabled item READMEs; older free-form status lines left untouched. No row: `learn-agentic-workflows` (local-only via `.git/info/exclude`) — no line invented. Template in `skills/create-work-item/SKILL.md` now writes `**Status:**` and `Created by:` lines, with a verification check. Hand table unchanged. Verify: `grep -c '^\*\*Status:\*\* '` = 1 for each of the 25.
- s3 · done
