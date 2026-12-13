---
id: 03-drift-skills
title: Drift + anti-pattern pass: skills/ (vendored: report only)
status: done
kind: work
wave: 1
blocked_by: []
sessions: [1]
---

## Goal

Manual pass over `skills/*/SKILL.md` and `.claude/commands/` wrappers. Workspace-authored skills: look for drift (a skill that says something different from `CONTEXT.md`, `docs/`, another skill, or the scripts it calls), mandated sub-agents or fixed reviewer rosters (#6: e.g. `doc-review`, `research-wave`), per-step checks (#1/#2), forced reasoning (#3), boosters (#9), and fixed steps where order doesn't matter (#4). Vendored skills (`skills/vendored-skills.md`): same lens, but mark every row `vendored — report only`. Read `skills/writing-for-agents/SKILL.md` first: it is this workspace's own style rule, and a finding that contradicts it is drift too.

Write findings to `work/harness-unhobbling/findings/{id}.md` as one table: `| # | file:line | category | evidence (quote) | proposed verdict | why |`. Category is an anti-pattern number from `source-notes.md` (1–9) or `drift`. Verdict is keep / soften / cut / drift-fix. Report only: change no template file in this node.

## Acceptance

- [x] `findings/03-drift-skills.md` exists with the table; vendored rows are marked
- [x] Every skill in `skills/` was opened at least once (list the ones with no findings in one line)
- [x] No file outside `work/harness-unhobbling/` changed

## Log
- s1 · started, tier standard unavailable (no runtime; session model)
- s1-b · opened all 58 skills/*/SKILL.md + 28 .claude/commands wrappers; wrote 35-row table to work/harness-unhobbling/findings/03-drift-skills.md (20 drift rows, 11 anti-pattern rows, 4 keep judgements; vendored rows marked "vendored — report only"; no-findings skills listed in one line)
- s1-b · `git status --short` shows only pre-existing ` M work/README.md`, `?? scripts/__pycache__/…pyc` (both in the session-start snapshot) and `?? work/harness-unhobbling/`; no template file changed
- s1-b · on disk: findings/03-drift-skills.md, report .agent-dispatch/03-drift-skills.report.md, this Log + 3 ticks. Not on disk: no fixes (report-only), no backlog cards, no decisions.md notes — those belong to 06-reconcile-w1
- s1 · done
