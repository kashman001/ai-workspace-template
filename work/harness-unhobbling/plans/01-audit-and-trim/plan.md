---
plan: 01-audit-and-trim
status: open
replan: structural   # 08-reconcile-w2 adds the fix waves from approved findings
default_tier: standard
---

# Plan 01 — Audit the template against "Unhobbling agent harnesses" and trim what no longer earns its cost

## Goal

Find every instruction, skill rule, doc and script prompt in the template that is one of the post's nine anti-patterns or has drifted from another file or the code (`work/harness-unhobbling/source-notes.md`), give each one a verdict the user approves, then land the fixes as small PRs and make drift detection recurring.

Wave 1 is research in parallel (the user runs the audits, agents do the manual passes and the ledger question). Wave 2 is the user's approval. Wave 3 (fixes) and the review wave are added by `08-reconcile-w2`.

## Not yet specified

- Wave 3 fix nodes: their number and file groups come from `findings.md` (added by `08-reconcile-w2`).
- Whether the budget-ledger result becomes its own work item (decided at `06-reconcile-w1`).
- The form of the recurring drift check (scheduled audit, `run-checks.sh` rule, or pre-commit) is decided once we've seen the kinds of drift found.
- Budget-ledger probe: recommend its own work item (findings.md, Budget-ledger outcome); decide at 07-approve-verdicts.
- The user's audit sessions created work/docs-prompt-audit, work/harness-audit-scripts, work/vendored-prompt-audit and commit b62ef3a on main; superseded by this item — retire once the user agrees.

## Out of scope

- Editing vendored skills in place (report upstream instead).
- Changing context-budget thresholds inside this plan (a promoted work item would own that).
- Evals with scored before/after runs: most of the template's instructions have no ground-truth answer. The ledger analysis is the one measured question.

## Replans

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
| 2 | 08-reconcile-w2 | reconcile | frontier | todo |
Frontier: 08-reconcile-w2. Remaining: 1 of 8. Sessions used: 1.
<!-- plan:end board -->
