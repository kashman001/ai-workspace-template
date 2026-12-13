---
id: 22-gv-upstream-drafts
title: GV-upstream — draft the upstream reports for vendored findings (no filing)
status: done
kind: work
wave: 5
blocked_by: [20-reconcile-w4]
sessions: [5]
---

## Goal

Draft one upstream report per `work/harness-unhobbling/findings.md` row with verdict `upstream-report` (F95–F97, F99–F113, F115–F119, F121, F122, and F94 as the high-priority one), grouped by upstream repo (Matt Pocock set, Addy Osmani set, pstack). Write them to `work/harness-unhobbling/upstream-reports.md`: for each, the upstream repo, file:line at our pinned commit, what's wrong, a suggested fix, and whether a local `workspace.patch` already covers it. Check each against the upstream's current HEAD first (`gh api`, read-only) and drop any that upstream already fixed. File nothing: filing is node `25-file-upstream`, a person's step.

## Acceptance

- [x] `upstream-reports.md` holds one entry per upstream-report row, or the row logged as already fixed upstream
- [x] Each entry checked against upstream HEAD, read-only
- [x] Nothing filed

## Log
- s5 · started, tier standard
- s5-g · upstream-reports.md: 26 rows → 27 entries (F107 split): mattpocock/skills 18 (F94 first), addyosmani/agent-skills 7, pstack 2. Checked at HEAD read-only (mp 8497ce4, addy 57d90c8, pstack aa9d1df). Dropped as fixed upstream: 0 (only line numbers moved). Local patch covers F94 fully; F100, F109 partly; F103 not. Each entry has "File?" yes/optional/no — yes: F94, F103, F110, F111, F115, F118, F121, F122.
- s5-g · found: skills/code-review/workspace.patch `Upstream: mattpocock/skills#1242` is closed not_planned and doesn't cover the cap → sync will wrongly hint "delete the patch" → node 26
- s5 · verified: commit 0ce43f9 touches only upstream-reports.md (225 lines, 27 entries, 3 upstream sections), cherry-picked as 335b1fa; spot-checked F103 at mattpocock/skills HEAD: skills/engineering/code-review/SKILL.md:66,:72 still say "Under 400 words". Nothing filed.
- s5 · done
