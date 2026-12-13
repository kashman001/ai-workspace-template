---
id: 18-g7-ops-knowledge
title: G7 — operational-knowledge.md (F82–F85, F87 :55)
status: done
kind: work
wave: 4
blocked_by: [14-reconcile-w3]
sessions: [5]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G7 (F82–F85 and F87 (line 55)), applying its verdict and the "User answers" section. Files: `docs/operational-knowledge.md`. F87: point at the canonical session-floor figure G5 put in `docs/context-budget.md` rather than restating a number. F83 is a cut.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.
G5's canonical figure: ~55K, `docs/context-budget.md` → "## Thresholds" → "Session floor" (PR #94).

## Acceptance

- [ ] Each G7 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s5 · started, tier standard
- s5-d · F82 drift-fix (session-keyed registry, read artifact=, pin with --session-id/--transcript); F83 cut (retired lock entry, TADR-0010); F84 worktree entry keeps only the pull rule; F85 path uses <cwd-slug>; F87 :55 points at context-budget.md "Session floor", no number — PR #97
- s5-d · run-checks 54/2: check-dependencies (host), A19c failed under concurrent agent suites (also on 2 "solo" re-runs with other suites live); docs-only change, suite doesn't read it
- s5-d · stale: work/harness-engineering/issues/03-promote-to-check.md:37 quotes the old heading (under work/, left). No backlog cards.
- s5 · verified: PR #97 base main, cut from current origin/main, 1 file (+17 −74), Decision: line present, diff read (F87 pointer, cwd-slug, --session-id). A19c re-run alone at 20-reconcile-w4.
- s5 · done
