---
id: 17-g6-structure-docs
title: G6 — structure docs (F68–F79)
status: doing
kind: work
wave: 4
blocked_by: [14-reconcile-w3]
sessions: [5]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G6 (F68–F79), applying its verdict and the "User answers" section. Files: the eight docs the rows name (`workspace-structure.md`, `recommended-tooling.md`, `agents/issue-tracker.md`, `template-usage.md`, `workspace-setup.md`, `for-non-engineers.md`, `remote-ide.md`, `runbooks/remote-ide.md`). Copies of the principles in `workspace-structure.md` become pointers to `CONTEXT.md` as G1 left it (F69). Count things on disk before writing a count.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.
Also from G1's Log: `docs/workspace-structure.html:1377-1389` carries the same old principles text as the .md (F69) — fix both.

## Acceptance

- [ ] Each G6 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s5 · started, tier standard
