---
id: 04-plan-column
title: Ticket 03 — Plan column
status: done
kind: work
wave: 2
blocked_by: [02-board-tracer]
sessions: [3]
---

## Goal

Ticket: issues/03-plan-column.md
Spec: S6

Each row shows the bound or single open plan with wave, done/total and blocked counts, `closed` when every plan is closed, `—` when there is none or only legacy single-file plans, using `plan.sh`'s JSON forms.

## Acceptance

- [x] Fixture: open plan, closed plan, legacy `plans/*.md`, no plans — each renders as specified, terminal and `--json`
- [x] A plan that fails to load shows an error marker in its row and the other rows still print

## Log
- s3 · started, tier standard

- s3: Plan column from one `plan.sh plans --json` call: error if any plan fails to load, else bound open plan, else latest open, else latest closed (`closed`); none/legacy → `—`. Seen to fail 14 (23 pass); then 37/0. Found: `plans --json` prints `[]` exit 0 with a jq error when a plan.md has an unknown status (`die` inside a command substitution) — plan note, not fixed here.
- s3 · done
