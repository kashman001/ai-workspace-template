---
id: 25-file-upstream
title: User files (or approves filing) the drafted upstream reports
status: todo
kind: hitl
wave: 6
blocked_by: [24-reconcile-w5]
sessions: []
---

## Goal

The user reads `work/harness-unhobbling/upstream-reports.md` and files the reports (or tells the agent which to file with `gh issue create`, one approval per repo). Filing publishes to someone else's repo, so the agent does not file on its own. Answer: `scripts/plan.sh done 25-file-upstream --by human --project=harness-unhobbling`, or `drop` with a reason.

## Acceptance

- [ ] The user filed, approved filing, or declined each report; issue URLs recorded in `upstream-reports.md`

## Log
