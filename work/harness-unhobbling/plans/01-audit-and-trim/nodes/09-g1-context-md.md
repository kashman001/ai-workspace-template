---
id: 09-g1-context-md
title: G1 — CONTEXT.md and context-budget.env comment (F01–F04, F06–F16)
status: done
kind: work
wave: 3
blocked_by: [08-reconcile-w2]
sessions: [4]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G1 (F01–F04, F06–F16), applying its verdict and the "User answers" section. Files: `CONTEXT.md` (edit it directly, never a symlink path) and the `context-budget.env` comment. Q1: keep `record` at unit boundaries, reworded as "ledger label + the fallback when no hook has spoken". Q3: the `ROLLOVER_RELAUNCH=auto` block becomes a one-line pointer to session-rollover step 6. Q4: "when the request is ambiguous or a wrong assumption would be costly, name it and ask"; drop the mandatory preamble. F05 stays as it is (Q2). Byte cap 16000 (`scripts/check-drift.sh` check 3); the result should be smaller than now. F92's `CONTEXT.md` lines belong to G9 (wave 5): leave them.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

## Acceptance

- [x] Each G1 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [x] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [x] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s4 · started, tier standard
- s4-a · G1 rows F01–F04, F06–F16 fixed in CONTEXT.md (15163→15051 bytes) + context-budget.env relaunch comment; Q1/Q3/Q4 applied, F05 untouched, F92 lines left for G9
- s4-a · run-checks 54 pass / 2 fail: check-dependencies (host: no gitleaks/hooksPath), test-session-loop-vscode A19c (also fails on clean origin/main worktree → pre-existing); check-drift exit 0 (1 WARN, TADR-0009 history)
- s4-a · stale out-of-group: workspace-structure.md:913-923 + workspace-structure.html:1377-1389 old principles (G6); context-budget.md:9, :269 (G5); session-rollover/SKILL.md:280 "First actions" (G3a/F31)
- s4 · verified: PR #93 (https://github.com/kashman001/ai-workspace-template/pull/93) open, base main, cut from origin/main, files CONTEXT.md + context-budget.env only, Decision: trailer present, 15051 bytes < 16000, read the diff (Q1/Q3/Q4 wording matches User answers). Run-checks box open: 2 failures are host/pre-existing, not passes.
- s4 · done
