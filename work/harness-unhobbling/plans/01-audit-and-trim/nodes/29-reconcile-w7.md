---
id: 29-reconcile-w7
title: Join wave 7 (close the plan)
status: doing
kind: reconcile
wave: 7
blocked_by: [28-review]
sessions: [7]
---

## Goal

Join wave 7 and close the plan: verify the review node on disk, record decisions, promote any lasting-weight Tier-2 note to an ADR, `done`, `sync`, then set `status: closed` in `plan.md` as the last write. Write the closing ledger block.

## Acceptance

- [ ] Verified on disk
- [ ] Decisions recorded (and promoted where lasting)
- [ ] Plan closed, `scripts/plan.sh check` silent

## Log
- s7 · started, tier frontier
