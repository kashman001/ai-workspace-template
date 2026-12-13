---
id: 08-reconcile-w2
title: Join wave 2: add the fix waves from the approved verdicts (structural replan)
status: todo
kind: reconcile
wave: 2
blocked_by: [07-approve-verdicts]
sessions: []
---

## Goal

Structural replan: from the approved `findings.md`, add wave 3 with one fix node per file group (each one is a small PR with a `Decision:` trailer, and backlog cards are opened or resolved), the recurring-drift-check node (including the wrapper-restates-steps check from Q5), and wave 3's reconcile node. Each fix node's Acceptance includes "docs describing this change updated". Then add a **docs-accuracy wave**: one node that checks every doc touching a changed behaviour (`CONTEXT.md`, `docs/`, `skills/vendored-skills.md`, explainer HTML, backlog) against the workspace's final state and fixes what's stale, plus its reconcile. Create the budget-probe work item (Q2). Then add the closing review wave (`review` node: run code-review on the work since the plan's base SHA, then its reconcile node).

## Acceptance

- [ ] Verified on disk: `findings.md` approval recorded
- [ ] Decisions recorded
- [ ] Wave 3 + review wave added, `## Replans` line written, `scripts/plan.sh check` silent

## Log
