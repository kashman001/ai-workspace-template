---
id: 24-reconcile-w5
title: Join wave 5
status: todo
kind: reconcile
wave: 5
blocked_by: [21-g9-mcp-config, 22-gv-upstream-drafts, 23-drift-check]
sessions: []
---

## Goal

Join wave 5. For each work node: verify its claims on disk (open the PR diff with `gh pr diff`, run the checks it names). Confirm the user has merged the wave's PRs; if any is unmerged, ask the user in the launcher (the next wave branches off `origin/main` and needs them). Apply the backlog-card updates the nodes listed, one at a time (`CONTEXT.md` → Template Backlog). Record decisions; replan within authority. Check `upstream-reports.md` is ready for the user; the launcher then carries node 25's question.

## Acceptance

- [ ] Verified on disk (PR diffs read, checks re-run), and the wave's PRs merged
- [ ] Decisions recorded, backlog cards applied
- [ ] Replan applied if any, `scripts/plan.sh check` silent

## Log
