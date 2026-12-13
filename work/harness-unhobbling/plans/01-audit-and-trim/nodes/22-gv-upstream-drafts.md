---
id: 22-gv-upstream-drafts
title: GV-upstream — draft the upstream reports for vendored findings (no filing)
status: doing
kind: work
wave: 5
blocked_by: [20-reconcile-w4]
sessions: [5]
---

## Goal

Draft one upstream report per `work/harness-unhobbling/findings.md` row with verdict `upstream-report` (F95–F97, F99–F113, F115–F119, F121, F122, and F94 as the high-priority one), grouped by upstream repo (Matt Pocock set, Addy Osmani set, pstack). Write them to `work/harness-unhobbling/upstream-reports.md`: for each, the upstream repo, file:line at our pinned commit, what's wrong, a suggested fix, and whether a local `workspace.patch` already covers it. Check each against the upstream's current HEAD first (`gh api`, read-only) and drop any that upstream already fixed. File nothing: filing is node `25-file-upstream`, a person's step.

## Acceptance

- [ ] `upstream-reports.md` holds one entry per upstream-report row, or the row logged as already fixed upstream
- [ ] Each entry checked against upstream HEAD, read-only
- [ ] Nothing filed

## Log
- s5 · started, tier standard
