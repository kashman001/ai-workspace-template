---
id: 20-reconcile-w4
title: Join wave 4
status: done
kind: reconcile
wave: 4
blocked_by: [15-g2-wrappers, 16-g3a-lifecycle-skills, 17-g6-structure-docs, 18-g7-ops-knowledge, 19-g8-plans-ceremony-zoom]
sessions: [5]
---

## Goal

Join wave 4. For each work node: verify its claims on disk (open the PR diff with `gh pr diff`, run the checks it names). Confirm the user has merged the wave's PRs; if any is unmerged, ask the user in the launcher (the next wave branches off `origin/main` and needs them). Apply the backlog-card updates the nodes listed, one at a time (`CONTEXT.md` → Template Backlog). Record decisions; replan within authority. 

## Acceptance

- [x] Verified on disk (PR diffs read, checks re-run), and the wave's PRs merged
- [x] Decisions recorded, backlog cards applied (in PR #102, awaiting the user's merge)
- [x] Replan applied if any, `scripts/plan.sh check` silent

## Log
- s5 · started, tier frontier
- s5 · verified on disk at each node's done (Logs s5 lines): PRs #97 (G7), #98 (G6), #99 (G3a), #100 (G8), #101 (G2) — each cut from 3678d04, in-group files (#99 also test-inbox.sh, justified), Decision: lines. Re-ran myself: check-drift fail-then-pass for class 6, test-check-drift 42/0.
- s5 · A19c root cause read: test-session-loop-vscode.sh:407 counts drivers host-wide → backlog L134 (PR #102). Not a regression of any wave PR.
- s5 · found: PR #96 committed scripts/__pycache__/*.pyc; checks rewrite them → untracked + `__pycache__/` ignored in PR #102.
- s5 · backlog: F91 (to-issues → to-tickets) + L134 + scorecard 13/179/5/0/6 in PR #102. Merging #102 was refused by the permission classifier → user's call.
- s5 · follow-ups written into node 23 (wrapper cap, A19c note) and node 26 (wave-4 stale docs list). No replan; no new decisions beyond the #102 commit's Decision: line.
- s5 · #97–#101 merged after required checks. #102 open: its merge was refused by the classifier, so it's the user's call; wave 5 doesn't depend on it.
- s5 · done
