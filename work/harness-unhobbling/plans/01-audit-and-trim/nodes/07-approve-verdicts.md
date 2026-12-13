---
id: 07-approve-verdicts
title: User approves, amends or rejects the verdict list in findings.md
status: done
kind: hitl
wave: 2
blocked_by: [06-reconcile-w1]
sessions: [1]
---

## Goal

The user reads `findings.md`: the open questions first, then the verdict table. They approve it, amend rows, or reject it. Cutting guidance is a judgment call, and some rules exist because of a past incident that the post's benchmark never saw. Answer: `scripts/plan.sh done 07-approve-verdicts --by human --project=harness-unhobbling` after editing `findings.md`, or `drop` with a reason to stop after the report.

## Acceptance

- [ ] `findings.md` marked approved (or amended) by the user

## Log
- s1 · started, tier frontier unavailable (no runtime; session model)
- human · done
