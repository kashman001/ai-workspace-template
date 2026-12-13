---
id: 08-reconcile-w2
title: Join wave 2: add the fix waves from the approved verdicts (structural replan)
status: done
kind: reconcile
wave: 2
blocked_by: [07-approve-verdicts]
sessions: [4]
---

## Goal

Structural replan: from the approved `findings.md`, add wave 3 with one fix node per file group (each one is a small PR with a `Decision:` trailer, and backlog cards are opened or resolved), the recurring-drift-check node (including the wrapper-restates-steps check from Q5), and wave 3's reconcile node. Each fix node's Acceptance includes "docs describing this change updated". Then add a **docs-accuracy wave**: one node that checks every doc touching a changed behaviour (`CONTEXT.md`, `docs/`, `skills/vendored-skills.md`, explainer HTML, backlog) against the workspace's final state and fixes what's stale, plus its reconcile. Create the budget-probe work item (Q2). Then add the closing review wave (`review` node: run code-review on the work since the plan's base SHA, then its reconcile node).

## Acceptance

- [x] Verified on disk: `findings.md` approval recorded
- [x] Decisions recorded
- [x] Wave 3 + review wave added, `## Replans` line written, `scripts/plan.sh check` silent

## Log
- s4 · started, tier frontier
- s4 · verified: 07-approve-verdicts done --by human; findings.md records Q1–Q8 answers + table approval (lines 15–26)
- s4 · decisions: decisions.md (fix PRs off origin/main; waves 3–5 split + GV three-way + drift check extends check-drift.sh)
- s4 · replan: added nodes 09–29 (waves 3–7), `## Replans` line written; budget probe → work/budget-probe (scaffolded, on work/README.md board)
- s4 · leftovers retired (user approved): root audit/ removed (byte-identical to work/harness-unhobbling/audit/), docs-prompt-audit/harness-audit-scripts/vendored-prompt-audit marked Superseded; b62ef3a already off main
- s4 · verdict: done. Ran `scripts/plan.sh check` (silent). No other checks apply (no code changed).
- s4 · done
