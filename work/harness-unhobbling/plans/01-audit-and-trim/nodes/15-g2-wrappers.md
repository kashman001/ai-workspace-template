---
id: 15-g2-wrappers
title: G2 — thin .claude/commands wrappers to pointers + wrapper-restates-steps check (F20–F22, Q5)
status: doing
kind: work
wave: 4
blocked_by: [14-reconcile-w3]
sessions: [5]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G2 (F20–F22), applying its verdict and the "User answers" section. Files: the 10 files under `.claude/commands/`. Q5: each wrapper becomes a 2–3 line pointer to its skill, keeping only boundary rules (e.g. `disable-model-invocation`, user-invoked-only). Add a check (a new class in `scripts/check-drift.sh`, with a test) that flags a wrapper restating its skill's steps; show it failing on today's wrappers before thinning them. `23-drift-check` folds it into the recurring check.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.
From G3b's Log: `.claude/commands/doc-review.md` still describes the old doc-review flow (parallel reviewer subagents).

## Acceptance

- [ ] Each G2 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s5 · started, tier standard
