---
id: 19-g8-plans-ceremony-zoom
title: G8 — plans.md, stakes-to-ceremony.md, zoom-model.md, backlog tip line (F86–F91)
status: done
kind: work
wave: 4
blocked_by: [14-reconcile-w3]
sessions: [5]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G8 (F86–F91), applying its verdict and the "User answers" section. Files: `docs/plans.md`, `docs/stakes-to-ceremony.md`, `docs/zoom-model.md`. F86/F87: use (or point at) G5's canonical figure. F91 is a backlog line: list it in the Log for the reconcile instead of editing the backlog here.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.
G5's canonical figure: ~55K, `docs/context-budget.md` → "## Thresholds" → "Session floor" (PR #94).

## Acceptance

- [ ] Each G8 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s5 · started, tier standard
- s5-e · F86 plans.md Sizing: node room = WARN minus session floor, points at context-budget.md "Session floor", no number; F87 (plans.md part) same; F88 softened (code-review on risky node diffs + final diff); F89 zoom-model 200K = STOP threshold less floor; F90 .claude/agents/repo-navigator.md path — PR #100 (3 files, +11 −9)
- s5-e · F91 not fixed here (backlog line): template-workspace-backlog.html:133 names `to-issues`, should be `to-tickets` → reconcile
- s5-e · run-checks final 55/1 (check-dependencies host; vscode suite passed that run); earlier runs hit A19c under concurrency, and shared-scratchpad logs crossed between agents
- s5 · verified: PR #100 base main at 3678d04, 3 files all G8, Decision: line present, diff read. Found while verifying: scripts/__pycache__/setup-vscode-rules.cpython-31{2,5}.pyc are tracked on main and checks rewrite them → candidate card at 20-reconcile-w4.
- s5 · done
