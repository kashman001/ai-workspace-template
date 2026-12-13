---
id: 27-reconcile-w6
title: Join wave 6
status: todo
kind: reconcile
wave: 6
blocked_by: [25-file-upstream, 26-docs-accuracy]
sessions: []
---

## Goal

Join wave 6. For each work node: verify its claims on disk (open the PR diff with `gh pr diff`, run the checks it names). Confirm the user has merged the wave's PRs; if any is unmerged, ask the user in the launcher (the next wave branches off `origin/main` and needs them). Apply the backlog-card updates the nodes listed, one at a time (`CONTEXT.md` → Template Backlog). Record decisions; replan within authority. 

## Acceptance

- [ ] Verified on disk (PR diffs read, checks re-run), and the wave's PRs merged
- [ ] Decisions recorded, backlog cards applied
- [ ] Replan applied if any, `scripts/plan.sh check` silent

## Log
