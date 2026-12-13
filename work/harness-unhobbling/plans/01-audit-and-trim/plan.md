---
plan: 01-audit-and-trim
status: open
replan: structural   # 08-reconcile-w2 adds the fix waves from approved findings
default_tier: standard
---

# Plan 01 — Audit the template against "Unhobbling agent harnesses" and trim what no longer earns its cost

## Goal

Find every instruction, skill rule, doc and script prompt in the template that is one of the post's nine anti-patterns or has drifted from another file or the code (`work/harness-unhobbling/source-notes.md`), give each one a verdict the user approves, then land the fixes as small PRs and make drift detection recurring.

Wave 1 is research in parallel (the user runs the audits, agents do the manual passes and the ledger question). Wave 2 is the user's approval. Waves 3–5 land the fixes as small PRs off `origin/main` (one per fix group), plus the recurring drift check; wave 6 files upstream reports (a person) and runs the docs-accuracy pass; wave 7 is code review.

## Not yet specified

- How many fix PRs a wave produces if a group splits at rollover (local replan at that reconcile).
- s4 · 14-reconcile-w3: check PR #94's silence-rule text against G4's final behaviour; archived backlog card L96 may need a hands-off-only note

## Out of scope

- Editing vendored skills in place (report upstream instead).
- Changing context-budget thresholds inside this plan (a promoted work item would own that).
- Evals with scored before/after runs: most of the template's instructions have no ground-truth answer. The ledger analysis is the one measured question.

## Replans

- 2026-12-12 (08-reconcile-w2): added waves 3–7 — fix groups G1–G9 + GV across waves 3–5 (wave limit 6, Fix-groups dependency order), GV split into local patch / upstream drafts / hitl filing, recurring drift check extending `check-drift.sh`, docs-accuracy wave 6, review wave 7 (base f8e3e64). Budget probe spun out to `work/budget-probe`. Structural replan.

<!-- plan:begin board -->
| Wave | Node | Kind | Tier | Status |
|---|---|---|---|---|
| 1 | 01-audit-runs | hitl | frontier | done |
| 1 | 02-drift-core-docs | work | standard | done |
| 1 | 03-drift-skills | work | standard | done |
| 1 | 04-drift-scripts | work | standard | done |
| 1 | 05-budget-ledger | work | standard | done |
| 1 | 06-reconcile-w1 | reconcile | frontier | done |
| 2 | 07-approve-verdicts | hitl | frontier | done |
| 2 | 08-reconcile-w2 | reconcile | frontier | done |
| 3 | 09-g1-context-md | work | standard | done |
| 3 | 10-g4-scripts | work | standard | doing |
| 3 | 11-g5-context-budget-doc | work | standard | done |
| 3 | 12-g3b-workspace-skills | work | standard | done |
| 3 | 13-gv-vendored-local | work | standard | done |
| 3 | 14-reconcile-w3 | reconcile | frontier | todo |
| 4 | 15-g2-wrappers | work | standard | todo |
| 4 | 16-g3a-lifecycle-skills | work | standard | todo |
| 4 | 17-g6-structure-docs | work | standard | todo |
| 4 | 18-g7-ops-knowledge | work | standard | todo |
| 4 | 19-g8-plans-ceremony-zoom | work | standard | todo |
| 4 | 20-reconcile-w4 | reconcile | frontier | todo |
| 5 | 21-g9-mcp-config | work | standard | todo |
| 5 | 22-gv-upstream-drafts | work | standard | todo |
| 5 | 23-drift-check | work | standard | todo |
| 5 | 24-reconcile-w5 | reconcile | frontier | todo |
| 6 | 25-file-upstream | hitl | frontier | todo |
| 6 | 26-docs-accuracy | work | standard | todo |
| 6 | 27-reconcile-w6 | reconcile | frontier | todo |
| 7 | 28-review | work | standard | todo |
| 7 | 29-reconcile-w7 | reconcile | frontier | todo |
Frontier: none (10-g4-scripts doing). Remaining: 17 of 29. Sessions used: 2.
<!-- plan:end board -->
