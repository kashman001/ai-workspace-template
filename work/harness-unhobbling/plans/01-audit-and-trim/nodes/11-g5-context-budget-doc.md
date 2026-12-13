---
id: 11-g5-context-budget-doc
title: G5 — docs/context-budget.md (F59–F67 + doc sides of F01, F50, F87)
status: done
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

- [x] Each G5 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [x] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/tests/test-doc-consistency.sh` and `scripts/run-checks.sh` pass
- [x] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s4 · started, tier standard
- s4-c · G5 fixed in docs/context-budget.md (F59–F67 + doc sides of F01, F50, F87), commit 0c49707, PR #94
- s4-c · F87 canonical session floor: ~55K, docs/context-budget.md → "## Thresholds" → "**Session floor — about 55K tokens.**" (source: work/context-decay/threshold-research.md:114, median 55.1K of 41 Opus 5.5 transcripts) → G7/G8 point there
- s4-c · test-doc-consistency 17/0; run-checks 54/2 (check-dependencies host; A19c also fails on clean origin/main)
- s4-c · assumed G4: only `silent` page + kill gated to hands-off; KILL_AFTER exported to hands-off child, prompt states limit; fallbacks 0 when unset — to confirm against G4 at 14-reconcile-w3
- s4-c · stale: context-budget.env:93-107 KILL_AFTER comment (sent to G4, s4); docs/plans.md:50 (G8); operational-knowledge.md:55 (G7); backlog archived card L96 may need a hands-off note (reconcile)
- s4 · verified: PR #94 (https://github.com/kashman001/ai-workspace-template/pull/94) open, base main, cut from origin/main, only docs/context-budget.md, Decision: trailer present; floor figure matches threshold-research.md:114; hands-off-only silence rule at :595. Checks box open (2 host/pre-existing failures). G4 consistency pending.
- s4 · done
