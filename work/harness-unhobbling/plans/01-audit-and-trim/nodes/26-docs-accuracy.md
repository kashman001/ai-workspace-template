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

## Acceptance

- [ ] Every doc listed by a fix node's Log checked, and each doc touching a changed behaviour read against the code
- [ ] Stale text fixed; `check-drift.sh` and `run-checks.sh` pass
- [ ] One PR open against `main`, `Decision:` trailer, URL in the Log

## Log
