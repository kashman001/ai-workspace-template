---
id: 05-provenance
title: Ticket 05 — Created-not-started and parent link
status: done
kind: work
wave: 2
blocked_by: [01-status-lines, 02-board-tracer]
sessions: [3]
---

## Goal

Ticket: issues/05-provenance.md
Spec: S10

Items with no session record or seq 0 show `created, not started`; the parent from the README's `Created by:` line shows in the row and `--json` (`created_by`).

## Acceptance

- [x] Fixture: unstarted item, item with `Created by: work/<parent>`, item with no line
- [x] Matches the template wording from ticket 01

## Log
- s3 · started, tier standard

- s3: `started` false (no record / seq 0) → OWNER `created, not started`; `created_by` = the `work/<parent>` token, else text before ` — `, else null; new CREATED BY column. Seen to fail 18; then 48/0. 7 old finished items show `created, not started` locally (no session-state.json) — per spec, reads oddly.
- s3 · done
