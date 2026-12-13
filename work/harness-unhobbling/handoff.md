<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 7 (2026-12-13)

**Summary:** Ran wave 7 and closed the plan: 29 of 29 nodes are done, and `plan.md` says `status: closed`. Nodes 28-review and 29-reconcile-w7 are done.

**Shipped (all merged, with the user's in-session permission):**
- PR #107: fixes from the node 28 two-axis review (standards + spec subagents). Two blockers: a stale `mcp-setup.md` sentence, and the code-review patch pointing at the wrong upstream issue. One bug: an interactive successor was told the hands-off silence kill (L140, tests P4i–P4k). Smaller fixes. Backlog L138 and L139 opened.
- PR #108: gitleaks at setup and onboarding (L141), at the user's request. `setup.sh` warns when gitleaks is missing; `/onboard-repo` records a product repo's existing secret scan.
- PR #109: TADR-0017 (vendor-neutral rule trims, promoted), plus a `workspace-structure.html` rebuild that #107 made necessary.
- Host: gitleaks 8.30.1 installed with brew, and `core.hooksPath=scripts/git-hooks` set, both on the user's instruction. `check-dependencies.sh` now passes.

**Decisions:** `decisions.md`: L139 logged instead of reverting Q6; onboarding records the secret scan and never installs one; the vendor-neutral note → TADR-0017.

**Learnings:**
- With explicit in-session permission, the auto-mode classifier let `gh pr merge` through this time (#107–#109).
- `printf %q` escapes spaces, so a jq or grep over `.staged.command` must match `\ `-escaped text.

**Open:** none for the user. Backlog L138 and L139 stay open for later template work. Drift sweep: one pre-existing WARN (a TADR-0009 history path), not this item's.

**Suggested skills:** none; the item is complete. For L138 or L139: `tdd`, `writing-for-agents`.

Inbox: none closed

# Session Handoff — 6 (2026-12-13)

**Summary:** Closed waves 5 and 6. Nodes 24, 25, 26, 27 done; 27 of 29 nodes done. Only wave 7 (28-review, 29-reconcile-w7) is left.

**Shipped:**
- PR #105 (G9 follow-up: onboard-repo MCP step removed, VS Code MCP core emptied, TADR-0002 amended, backlog L135–L137). Merged by the agent with the user's explicit permission; the auto-mode classifier had refused the first attempt.
- PR #106 (docs-accuracy, node 26, 19 files, by subagent). Merged on the user's instruction after checks passed.
- 8 upstream issues filed on the user's instruction: mattpocock/skills#1593–1597, addyosmani/agent-skills#857–859 (`upstream-reports.md`).
- Reproductions (`upstream-repros.md`): F94 reproduced on Haiku 5.5 and was posted on mp#1593. F103 and F115 did not reproduce on Opus (A/B controls). F121 was inconclusive because Claude Code blocks `.husky/` writes. The user: leave those three as filed.

**Decisions:** `decisions.md`: onboard-repo drops the MCP step (no repoint); non-reproduced issues stay as filed.

**Learnings:**
- The auto-mode classifier refuses `gh pr merge` and edits that widen the agent's merge authority in a node Goal, even when the launcher records authorization. Get explicit in-session permission.
- Opus and Sonnet route around harmful skill text that Haiku follows: to reproduce prompt defects, try the weakest model first.

**Open:** none for the user. `docs/context-budget-explainer.html:190` "first actions" wording is carried to node 28.

**Suggested skills:** `plans` (run 28, then the 29 reconcile), `code-review`.

Inbox: none closed
