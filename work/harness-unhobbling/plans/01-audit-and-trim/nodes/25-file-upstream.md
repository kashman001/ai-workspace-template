---
id: 25-file-upstream
title: User files (or approves filing) the drafted upstream reports
status: done
kind: hitl
wave: 6
blocked_by: [24-reconcile-w5]
sessions: [6]
---

## Goal

The user reads `work/harness-unhobbling/upstream-reports.md` and files the reports (or tells the agent which to file with `gh issue create`, one approval per repo). Filing publishes to someone else's repo, so the agent does not file on its own. Answer: `scripts/plan.sh done 25-file-upstream --by human --project=harness-unhobbling`, or `drop` with a reason.

## Acceptance

- [x] The user filed, approved filing, or declined each report; issue URLs recorded in `upstream-reports.md`

## Log
- s6 · the user told the agent to file the eight "File? yes" reports. Filed with `gh issue create` after a duplicate search and a re-check at mattpocock 7dd7987 (only README changed since 8497ce4) and addy 57d90c8: mattpocock/skills#1593 (F94, links #558), #1594 (F103), #1595 (F111), #1596 (F115), #1597 (F121); addyosmani/agent-skills#857 (F110), #858 (F118), #859 (F122). URLs recorded in upstream-reports.md. The remaining 19 drafts (optional/no) were not filed. The patch Upstream: lines (code-review → #1594, setup-matt-pocock-skills → #1593) go into node 26's PR.
- s6 · started, tier frontier
- human · done
