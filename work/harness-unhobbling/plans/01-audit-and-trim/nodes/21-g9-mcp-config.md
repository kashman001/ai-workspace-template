---
id: 21-g9-mcp-config
title: G9 — move graphify out of core MCP into mcp-fragments/ (F92)
status: done
kind: work
wave: 5
blocked_by: [20-reconcile-w4]
sessions: [5]
---

## Goal

Fix every `work/harness-unhobbling/findings.md` row whose `group` column names G9 (F92), applying its verdict and the "User answers" section. Files: `.mcp.json.example`, `docs/mcp-setup.md`, `mcp-fragments/`, and the two `CONTEXT.md` lines F92 names. Move graphify out of the core MCP set into a fragment, matching CLI-first and "optional". Re-check the `CONTEXT.md` byte budget.

Rules: vendor-neutral (`work/harness-unhobbling/decisions.md`) — a rule a hook makes redundant only in some runtimes is kept or moved to an adapter, never cut. Edit only this group's files; a row that needs another group's file goes in the Log as a follow-up for the reconcile. Backlog cards are not edited here: list the cards to open or resolve in the Log; the reconcile applies them one at a time.

Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

## Acceptance

- [ ] Each G9 row fixed per its verdict and the User answers, or logged with the reason it wasn't
- [ ] Docs describing this change updated; docs outside the group that the change makes stale are listed in the Log for the docs-accuracy wave
- [ ] `scripts/run-checks.sh` passes (name any skipped check as skipped)
- [ ] One PR open against `main` from a branch cut from `origin/main`, `Decision:` trailer in the commit, URL in the Log

## Log
- s5 · started, tier standard
- s5-f · F92 fixed — PR #103 (5 files, +38 −28): core .mcp.json.example wires no server; graphify-mcp → new mcp-fragments/graphify.json; mcp-fragments/README.md, docs/mcp-setup.md, 2 CONTEXT.md lines updated. CONTEXT.md 15076 bytes (limit CONTEXT_MAX_BYTES=16000, scripts/check-drift.sh:32).
- s5-f · run-checks 55/1 (check-dependencies host); vscode suite passed in that run
- s5-f · out-of-group follow-ups (→ 24-reconcile-w5): .vscode/mcp.json.example:2 still wires graphify in core; TADR-0002 (docs/template-adr/0002-lean-by-default-tool-loading.md:22) "core carries only graphify" needs an amendment; scripts/onboard-repo.sh:80-83 copies .mcp.json and prints "graphify server included" (now false)
- s5-f · stale docs (→ node 26): docs/template-usage.md:107; docs/setup-guide.html:19, :138, :293; docs/recommended-tooling.md:418-420
- s5 · verified: PR #103 base main at 96ff4c1, 5 files all G9, Decision: line present; read .mcp.json.example (mcpServers {}) and the new fragment on the branch.
- s5 · done
