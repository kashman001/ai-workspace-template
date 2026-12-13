---
id: 13-gv-vendored-local
title: GV-local — vendored skills: F94 local patch first, then our own drift-fixes via workspace.patch
status: done
kind: work
wave: 3
blocked_by: [08-reconcile-w2]
sessions: [4]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names GV (local part) (F94 first, then the rows whose verdict is `drift-fix (ours)`: F98, F114, F120, and any `upstream-report` row the user asked to patch locally first), applying its verdict and the "User answers" section. Files: `workspace.patch` files and our adapted headers under the vendored skills; `skills/vendored-skills.md` belongs to G3b. Never edit a vendored skill in place: change it through its `workspace.patch` (see `skills/vendored-skills.md` → refresh). F94 (setup-matt-pocock-skills offering to `git mv` CONTEXT.md and writing through the symlink) lands first, as its own commit. Upstream reports are drafted by `22-gv-upstream-drafts`, not here.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

## Acceptance

- [x] Each GV (local part) row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [x] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] the vendored refresh/patch check re-applies cleanly and `scripts/run-checks.sh` passes
- [x] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s4 · started, tier standard
- s4-e · F94: new skills/setup-matt-pocock-skills/workspace.patch (CONTEXT.md not a legacy glossary; edit a symlink's target; existing docs/agents/ output wins), own commit 004dc5c
- s4-e · F98 triage adapted header; F114 constraint-driven-development patch+SKILL.md (project's agent context file); F120 blast-radius patch+SKILL.md step 6 (fresh agent default, second CLI only with go-ahead) — commit 651e53b
- s4-e · sync check: cloned the 3 upstreams at pinned commits into scratchpad, ran scripts/sync-vendored-skills.sh — no-op before and after edits; negative control (in-place edit without patch) was reverted by the sync
- s4-e · run-checks: 54 pass, 2 fail — check-dependencies (no gitleaks / hooksPath on this host) and test-session-loop-vscode A19c (machine-wide process count; concurrent suites)
- s4-e · follow-up for G3b-owned skills/vendored-skills.md: mark setup-matt-pocock-skills (patched); update constraint-driven-development (~:174) and blast-radius (~:208) entries → docs-accuracy wave 6 (G3b PR already in flight)
- s4 · verified: PR #92 (https://github.com/kashman001/ai-workspace-template/pull/92) open, base main, branch cut from origin/main, 7 files all GV-local, both commits carry Decision:, read the F94 patch diff. check-dependencies fails on the work branch too (no gitleaks, no hooksPath) → environment, not this PR. A19c not re-run (contention claim unverified; re-run at reconcile). Run-checks box left open for that reason.
- s4 · done
