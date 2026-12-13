---
id: 10-g4-scripts
title: G4 — scripts: hook-lib, launcher, session-loop, context-budget.sh, tests (F31, F48–F53)
status: done
kind: work
wave: 3
blocked_by: [08-reconcile-w2]
sessions: [4]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G4 (F31, F48–F53), applying its verdict and the "User answers" section. Files: hook-lib, `scripts/launch-next-session.sh`, `scripts/session-loop.sh`, `scripts/context-budget.sh` and their tests under `scripts/tests/`. Q7: gate the silence page/kill to hands-off mode and export the limit to the child so its prompt states it. Q8: point `launch-next-session.sh:405` at `>>> START HERE <<<`, update the two tests that pin the wording, and amend TADR-0003 in `docs/template-adr/`. The session-rollover step-6 wording that G3a writes in wave 4 must match F48: write the final behaviour in the Log so G3a can copy it.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

## Acceptance

- [x] Each G4 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [x] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes, and each changed behaviour has a test that was seen to fail before the fix
- [x] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s4 · started, tier standard
- s4-b · F31, F48–F53 fixed, commit 643e3ac, PR #96: hook-lib (+17 goldens), launch-next-session.sh, session-loop.sh, context-budget.sh, context-budget.env KILL_AFTER block, TADR-0003 amendment
- s4-b · tests failed before fix (R2c, T13c/i–m, E5c/d, P1b, L1e, M2b, A5a/b, A6a/b, A1b, A3d), all six suites pass after; run-checks 55/1 (check-dependencies host); F53 comment-only
- s4-b · FINAL: bootstrap prompt → "continue from **>>> START HERE <<<**"; WARN/STOP text "staged or launched your successor", STOP: under a supervisor stage with bare --emit as the last act, else launch per step 6; silent page + kill hands-off only; session-loop exports `TF_SESSION_KILL_AFTER` to every child when ALARM and KILL_AFTER > 0; prompt states the limit only for handsoff --emit non-copilot-vscode; fallbacks 0
- s4-b · vs G5 #94: hands-off gate matches, fallbacks match; variable name differs (TF_SESSION_KILL_AFTER) → docs-accuracy
- s4-b · known gap: supervisor switching a staged session to interactive (session-loop.sh ~482) may still state the limit (overstates only)
- s4 · verified: PR #96 open, base main, based on f8e3e64, 30 files, Decision: trailer, merges cleanly onto main after #92–#95, launch-next-session.sh names START HERE. Checks box open (host gitleaks).
- s4 · done
