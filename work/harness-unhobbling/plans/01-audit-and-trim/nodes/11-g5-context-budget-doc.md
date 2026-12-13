---
id: 11-g5-context-budget-doc
title: G5 — docs/context-budget.md (F59–F67 + doc sides of F01, F50, F87)
status: doing
kind: work
wave: 3
blocked_by: [08-reconcile-w2]
sessions: [4]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G5 (F59–F67 plus the doc sides of F01, F50, F87), applying its verdict and the "User answers" section. Files: `docs/context-budget.md`. F87: this doc holds the one canonical session-floor figure; write it in the Log so G7 and G8 can point at it. Q7: one rule for the silence limit, matching G4's code (hands-off only). F01: the WARN rule says the same thing as session-rollover and `CONTEXT.md`.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

## Acceptance

- [ ] Each G5 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/tests/test-doc-consistency.sh` and `scripts/run-checks.sh` pass
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s4 · started, tier standard
