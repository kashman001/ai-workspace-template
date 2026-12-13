---
id: 12-g3b-workspace-skills
title: G3b — other workspace skills + vendored-skills.md (F32–F45)
status: done
kind: work
wave: 3
blocked_by: [08-reconcile-w2]
sessions: [4]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G3b (F32–F45), applying its verdict and the "User answers" section. Files: `skills/{rlm,onboard-repo,doc-review,why,research-wave,plans,design-for-testability,decision-log}` and `skills/vendored-skills.md`. Read `skills/writing-for-agents/SKILL.md` first. Q1: onboard-repo and rlm record the budget once per repo / per phase. Q6: doc-review, why and the research-wave pass brief say when a separate agent is worth it and let the agent choose the count; shorten doc-review's gate; keep research-wave's pipeline and independence rule (F47).

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

## Acceptance

- [x] Each G3b row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [x] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [x] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s4 · started, tier standard
- s4-d · F36/F37 doc-review (one-message gate, agent picks subagent count); F38 why; F39–F41 research-wave (F47 pipeline kept); F35 onboard-repo once per repo, rlm once per phase (Q1); F32/F34/F43 rlm; F32/F33 vendored-skills.md; F42/F45 plans; F44 design-for-testability — commit 9bad30d, PR #95
- s4-d · not changed: F45 decision-log (check already stated once); F45 design-for-testability "Write down" lines are outputs, not checks
- s4-d · run-checks 55/1 (check-dependencies: no gitleaks on host → pre-commit secret scan likely didn't run on this commit); check-skill-descriptions pass
- s4-d · stale: CONTEXT.md:127 "six-reviewer critique"; .claude/commands/doc-review.md old flow (G2); context-budget.md:953-954 "every phase boundary"/"Mandatory" + :1137 example label; research-wave "five to eight agents per subject" cost line may overstate
- s4 · verified: PR #95 (https://github.com/kashman001/ai-workspace-template/pull/95) open, base main, cut from origin/main, 11 files all G3b, Decision: trailer, sampled onboard-repo + pass-brief diffs match Q1/Q6. Checks box open (host gitleaks).
- s4 · done
