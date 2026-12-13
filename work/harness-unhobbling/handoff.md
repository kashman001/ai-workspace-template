<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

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

# Session Handoff — 5 (2026-12-13)

**Summary:** Closed waves 3, 4 and the work half of 5. Merged #96; ran `14-reconcile-w3`; dispatched and verified wave 4 (PRs #97–#101) and wave 5 (21 → #103, 22 → `upstream-reports.md`, 23 → #104); `20-reconcile-w4` done with backlog PR #102 (L134, F91, untrack `.pyc`). All PRs #92–#104 merged. Next: `24-reconcile-w5`.

**Decisions:** L96 note handed to node 26 instead of a one-line PR; `.pyc` untracked in #102 instead of a card (#96 committed them). Both in the commits' `Decision:` lines.

**Current state:** branch `work/harness-unhobbling` committed; no worktrees left. Node 24 carries a G9 follow-up fix PR; node 26's Goal holds every stale-doc follow-up from waves 3–5. Untracked `work/harness-audit-scripts/`, `work/vendored-prompt-audit/` are the user's old audit leftovers (not this item's). The work branch is behind `main` (it holds only plan state); fix PRs branch off `origin/main`.

**Open questions:** none blocking. Node 25 (file upstream reports) is the user's step.

**Suggested skills:** `plans` (reconcile 24), `writing-for-agents`, `code-review` (wave 7).

Learnings:
- A19c (`test-session-loop-vscode.sh:407`) counts drivers host-wide, so parallel agents' check runs fail it — backlog L134.
- The permission classifier refused auto-merging a PR that untracks files (#102) though plan PRs merged fine; the user then approved it.
- The user wants WARN rollovers to happen without asking when they've said they're away; set `ROLLOVER_RELAUNCH=auto` in this item's `context-budget.env`.

Inbox: none closed

# Session Handoff — 4 (2026-12-12)

**Summary:** Ran `08-reconcile-w2` (structural replan): added waves 3–7 (nodes 09–29). Created `work/budget-probe` (Q2). Retired the audit leftovers with the user's OK: root `audit/` removed, three items marked Superseded (b62ef3a was already off `main`). Dispatched wave 3 (09–13) as five worktree subagents.

**Decisions:** `decisions.md`: fix PRs branch off `origin/main` (user's choice), wave split + GV three-way split + drift check extends `check-drift.sh`.

**Current state:** commit a93d8f4 on `work/harness-unhobbling` holds the replan. Nodes 09–13 `doing`. Subagent prompt shape: read the node + findings rows on the work branch, copy them out, `git switch -c fix/hu-<slug> origin/main`, edit only the group's files, run checks, commit with `Decision:` trailer, push, `gh pr create`, never merge; don't touch plan files; report Log lines + PR URL + commands + stale out-of-group docs.

**Open questions:** none blocking. The user merges each wave's PRs before its reconcile.

Learnings:
- zsh doesn't word-split `$VAR`: pass `--project=<item>` as one word to `plan.sh` in shell helpers.
- `git add` with a pathspec that no longer exists aborts the whole add; the commit then holds only what was already staged. Check `git show --stat` after committing.

Later: all five wave-3 nodes done after on-disk checks (PR diffs, trailers, base). The user authorized merging; #92–#95 merged after green checks, #96 queued behind its checks. G4 renamed the exported limit `TF_SESSION_KILL_AFTER` (G5's doc says otherwise → node 26). Follow-ups were written into nodes 15, 16, 17, 18, 19, 26. Rolled over at WARN (~175K).
- Every agent's run-checks hit the same two host failures: no gitleaks/hooksPath, and A19c (also fails on a clean main). So the pre-commit secret scan didn't run locally; CI's secret-scan job passed on each PR.

Inbox: none closed

