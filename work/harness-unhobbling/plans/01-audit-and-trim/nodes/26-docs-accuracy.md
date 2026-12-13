---
id: 26-docs-accuracy
title: Docs-accuracy pass: every doc touching a changed behaviour matches the final state
status: todo
kind: work
wave: 6
blocked_by: [24-reconcile-w5]
sessions: []
---

## Goal

Check every doc that touches a behaviour changed in waves 3–5 against the workspace's final state on `origin/main`, and fix what's stale: `CONTEXT.md`, `docs/` (start from `docs/README.md`), `skills/vendored-skills.md`, the explainer HTML files, `README.md`, and the backlog. Inputs: the merged PRs of this plan (`gh pr list --state merged --search 'head:fix/hu-'`) and the out-of-group docs the fix nodes listed in their Logs. Run `scripts/check-drift.sh` and `scripts/run-checks.sh`. Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.
Known stale lines carried from wave 3 (owners already done): `CONTEXT.md:127` "six-reviewer critique" (doc-review now picks its count); `docs/context-budget.md:953-954` "record at every phase boundary"/"Mandatory" and `:1137` example label (rlm/onboard-repo now once per phase/repo); `skills/vendored-skills.md` — mark setup-matt-pocock-skills *(patched)* and update the constraint-driven-development (~:174) and blast-radius (~:208) entries to PR #92's wording; research-wave's "five to eight agents per subject" cost line; `docs/template-adr/0016:24` stays (dated record).
From G4 (PR #96): `docs/context-budget.md` :422 prompt text, :727 "staged your successor … a bare --emit", watchdog section must name `TF_SESSION_KILL_AFTER` (exported to every child; stated only in hands-off prompts).

From 14-reconcile-w3: archived backlog card L96's Fixed note says the watchdog kills on silence "in either mode"; since #96 the silent page + kill are hands-off only (`docs/context-budget.md` "One rule for silence"). Append a dated note to the card, not a rewrite.

## Acceptance

- [ ] Every doc listed by a fix node's Log checked, and each doc touching a changed behaviour read against the code
- [ ] Stale text fixed; `check-drift.sh` and `run-checks.sh` pass
- [ ] One PR open against `main`, `Decision:` trailer, URL in the Log

## Log
