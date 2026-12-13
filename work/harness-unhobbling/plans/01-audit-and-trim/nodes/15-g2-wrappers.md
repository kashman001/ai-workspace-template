---
id: 15-g2-wrappers
title: G2 — thin .claude/commands wrappers to pointers + wrapper-restates-steps check (F20–F22, Q5)
status: done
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
- s5-a · F20/F21/F22 fixed — PR #101 (12 files, +66 −101): 10 wrappers → $ARGUMENTS line + "Run the x skill"; boundary rules kept: /decision `promote` routing, /plan first-word routing, checkpoint's Claude-only /compact line. Triage tracker block dropped (skill carries it). doc-review description → "independent reviewer lenses" (G3b follow-up).
- s5-a · new check: check-drift.sh class 6 (list, step sequence, ≥2 arrows on a line, >8 body lines) + test-check-drift.sh D8; fail-then-pass: 10 DRIFT lines on old wrappers → exit 0
- s5-a · run-checks 54/2 (check-dependencies host; A19c under concurrency, 116/0 once no other suite ran)
- s5-a · follow-up → 23-drift-check: WRAPPER_MAX_LINES=8 because to-spec, wayfinder, create-work-item have 7-line bodies; thin those (move to-spec/wayfinder Claude-only tracker notes into the skills, vendor-neutral) then lower toward Q5's 2–3 lines
- s5-a · stale (→ node 26): docs/workspace-structure.md:606, :674-685, :756 (check-drift classes lack class 6), :430-432 "Commands mirror" wording
- s5 · verified: PR #101 base main at 3678d04, 12 files (10 G2 + check + test), Decision: line present; re-ran myself: check-drift on the branch with main's wrappers → 10 "restates its skill", branch as-is → exit 0, test-check-drift 42/0.
- s5 · done
