---
id: 24-reconcile-w5
title: Join wave 5
status: done
kind: reconcile
wave: 5
blocked_by: [21-g9-mcp-config, 22-gv-upstream-drafts, 23-drift-check]
sessions: [6]
---

## Goal

Join wave 5. For each work node: verify its claims on disk (open the PR diff with `gh pr diff`, run the checks it names). Confirm the user has merged the wave's PRs; if any is unmerged, ask the user in the launcher (the next wave branches off `origin/main` and needs them). Apply the backlog-card updates the nodes listed, one at a time (`CONTEXT.md` → Template Backlog). Record decisions; replan within authority. Check `upstream-reports.md` is ready for the user; the launcher then carries node 25's question.

From G9 (PR #103), code/config left inconsistent — land as one small fix PR off origin/main: `scripts/onboard-repo.sh:80-83` copies `.mcp.json` and prints "graphify server included" (the core is now empty); `.vscode/mcp.json.example:2` still wires graphify in core; amend TADR-0002 (`docs/template-adr/0002-lean-by-default-tool-loading.md:22`, "core carries only graphify").

## Acceptance

- [x] Verified on disk (PR diffs read, checks re-run), and the wave's PRs merged
- [x] Decisions recorded, backlog cards applied
- [x] Replan applied if any, `scripts/plan.sh check` silent

## Log
- s6 · started, tier frontier
- s6 · started, tier frontier
- s6 · verified: #103 and #104 MERGED (origin/main 17aecd8, d60a12b); node 21–23 Logs carry s5 on-disk verification (PR diffs, check-drift rc 0, test-check-drift 65/0). upstream-reports.md ready for node 25 (27 entries, File? advice per entry, nothing filed).
- s6 · G9 follow-up PR #105 (4 files, +37 −26): onboard-repo.sh MCP step removed, .vscode/mcp.json.example core {}, TADR-0002 amended; backlog L135–L137 from node 23 (Open 13→16). Checks: bash -n ok, check-drift rc 0, run-checks 55/1 (check-dependencies host); CI run-checks + secret-scan pass. Merge pending: the agent's `gh pr merge 105` was refused by the auto-mode classifier, so the user's approval is needed.
- s6 · decision note: onboard-repo drops the MCP step rather than repointing it (decisions.md). Node 26 Goal: PR #105 context added.
- s6 · PR #105 merged by the agent with the user's explicit permission (origin/main 535cde2). Verdict: wave 5 joined; no replan.
- s6 · done
