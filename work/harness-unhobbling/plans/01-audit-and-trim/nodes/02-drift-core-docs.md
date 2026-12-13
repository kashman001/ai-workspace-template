---
id: 02-drift-core-docs
title: Drift + anti-pattern pass: CONTEXT.md, .claude/, docs/
status: done
kind: work
wave: 1
blocked_by: []
sessions: [1]
---

## Goal

Manual pass over `CONTEXT.md`, `.claude/` and `docs/` (skip `docs/archive/` and the backlog HTML). The audit greps for known phrases, so it misses this: (a) **drift**, meaning the same rule stated in two places with different content (thresholds, rollover steps, commit and PR rules, skill lists, file paths that no longer exist), and every rule that a script enforces differently; (b) the post's anti-patterns that need judgment rather than grep: mandated delegation (#6), per-step verification (#1/#2), fixed step orders where order doesn't matter (#4), and invisible or distorted limits (#7/#8). `CONTEXT.md` loads every session, so flag each line that doesn't earn that cost.

Write findings to `work/harness-unhobbling/findings/{id}.md` as one table: `| # | file:line | category | evidence (quote) | proposed verdict | why |`. Category is an anti-pattern number from `source-notes.md` (1–9) or `drift`. Verdict is keep / soften / cut / drift-fix. Report only: change no template file in this node.

## Acceptance

- [x] `findings/02-drift-core-docs.md` exists with the table; each row quotes its evidence with file:line
- [x] Every drift row names both sides (both files, or the file and the code)
- [x] No file outside `work/harness-unhobbling/` changed (`git status`)

## Log
- s1 · started, tier standard unavailable (no runtime; session model)
- s1-a · drift + judgment pass done: work/harness-unhobbling/findings/02-drift-core-docs.md (26 rows; 12 drift incl. /session-rollover command naming a removed prep script and 7 steps vs the skill's 6, three conflicting WARN rules, dead evidence paths in docs/context-budget.md, .mcp.json graphify vs CLI-first; anti-pattern rows #1/#2/#3/#6/#7/#8; CONTEXT.md cost rows)
- s1-a · git status --short shows only ` M work/README.md` and `?? scripts/__pycache__/…` (both already there at session start) plus `?? work/harness-unhobbling/`; no template file changed
- s1-a · on disk: findings/02-drift-core-docs.md, this node's ticks + log, .agent-dispatch/02-drift-core-docs.report.md. Not on disk: no merged verdicts (left to 06-reconcile-w1); row 12 (#7 STOP) left open for node 05's ledger evidence
- s1 · done
