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

From G9 (PR #103), code/config left inconsistent — land as one small fix PR off origin/main: `scripts/onboard-repo.sh:80-83` copies `.mcp.json` and prints "graphify server included" (the core is now empty); `.vscode/mcp.json.example:2` still wires graphify in core; amend TADR-0002 (`docs/template-adr/0002-lean-by-default-tool-loading.md:22`, "core carries only graphify").

## Acceptance

- [ ] Verified on disk (PR diffs read, checks re-run), and the wave's PRs merged
- [ ] Decisions recorded, backlog cards applied
- [ ] Replan applied if any, `scripts/plan.sh check` silent

## Log
