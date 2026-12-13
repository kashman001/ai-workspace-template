---
id: 10-g4-scripts
title: G4 — scripts: hook-lib, launcher, session-loop, context-budget.sh, tests (F31, F48–F53)
status: doing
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

- [ ] Each G4 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes, and each changed behaviour has a test that was seen to fail before the fix
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s4 · started, tier standard
