---
id: 26-docs-accuracy
title: Docs-accuracy pass: every doc touching a changed behaviour matches the final state
status: doing
kind: work
wave: 6
blocked_by: [24-reconcile-w5]
sessions: [6]
---

## Goal

Check every doc that touches a behaviour changed in waves 3–5 against the workspace's final state on `origin/main`, and fix what's stale: `CONTEXT.md`, `docs/` (start from `docs/README.md`), `skills/vendored-skills.md`, the explainer HTML files, `README.md`, and the backlog. Inputs: the merged PRs of this plan (`gh pr list --state merged --search 'head:fix/hu-'`) and the out-of-group docs the fix nodes listed in their Logs. Run `scripts/check-drift.sh` and `scripts/run-checks.sh`. Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.
Known stale lines carried from wave 3 (owners already done): `CONTEXT.md:127` "six-reviewer critique" (doc-review now picks its count); `docs/context-budget.md:953-954` "record at every phase boundary"/"Mandatory" and `:1137` example label (rlm/onboard-repo now once per phase/repo); `skills/vendored-skills.md` — mark setup-matt-pocock-skills *(patched)* and update the constraint-driven-development (~:174) and blast-radius (~:208) entries to PR #92's wording; research-wave's "five to eight agents per subject" cost line; `docs/template-adr/0016:24` stays (dated record).
From G4 (PR #96): `docs/context-budget.md` :422 prompt text, :727 "staged your successor … a bare --emit", watchdog section must name `TF_SESSION_KILL_AFTER` (exported to every child; stated only in hands-off prompts).

From 14-reconcile-w3: archived backlog card L96's Fixed note says the watchdog kills on silence "in either mode"; since #96 the silent page + kill are hands-off only (`docs/context-budget.md` "One rule for silence"). Append a dated note to the card, not a rewrite.

From wave 4 (PRs #97–#101), stale outside their groups:
- `README.md:48` "only six terms" (glossary has seven; heading no longer counts); `docs/setup-guide.html:280-282` bootstrap not marked as the degraded path (F76); `SPEC.md:8` points at a section that is now a pointer to `CONTEXT.md` (G6)
- `docs/inbox.md:132` "First actions" → START HERE; `docs/context-budget.md:429` old bootstrap prompt; `docs/operational-knowledge.md:338` anchors ledger patches on `^# Session Handoff`, conflicting with the new `-->` insert rule in work-directory-conventions.md; `scripts/check-ledger.py:9` and `scripts/tests/test-check-ledger.py:8` cite a section "handoff.md — the ledger" that is really "Ledger (`handoff.md`)" (G3a)
- `docs/workspace-structure.md:606`, `:674-685`, `:756` list check-drift classes without class 6 (wrappers), and `:430-432` "Commands mirror" still says one delegating paragraph — should be pointer + boundary rules, enforced by check-drift (G2; check against node 23's PR, which also edits this doc)

From node 22: `skills/code-review/workspace.patch` names `Upstream: mattpocock/skills#1242`, closed not_planned and unrelated to the word cap, so `sync-vendored-skills.sh` will wrongly hint the patch can go. Fix the `Upstream:` line (see `upstream-reports.md` F103).

From G9 (PR #103): `docs/template-usage.md:107` "core server set only (graphify)"; `docs/setup-guide.html:19`, `:138`, `:293` call graphify the core MCP; `docs/recommended-tooling.md:418-420` says `.mcp.json.example` pre-wires it and onboard-repo copies it. Since PR #105 onboard-repo has no MCP step at all, so docs that say it wires graphify are stale too (`skills/onboard-repo/SKILL.md:55` "or the graphify MCP tools" is still true when the fragment is loaded). PR #105 also added backlog L135–L137; the backlog is current through wave 5.

## Acceptance

- [ ] Every doc listed by a fix node's Log checked, and each doc touching a changed behaviour read against the code
- [ ] Stale text fixed; `check-drift.sh` and `run-checks.sh` pass
- [ ] One PR open against `main`, `Decision:` trailer, URL in the Log

## Log
- s6 · started, tier standard
