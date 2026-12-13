# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the video's drift lesson to this template, for every runtime (Claude Code, Codex, Copilot, Gemini, OpenCode). Findings are approved and the fix waves (3–7) are planned. What's left: land the fixes as small PRs, make drift detection recurring, check the docs match, review.

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle pending entries first. A pending `steer` overrides this list.
3. Waves 3 and 4 are closed: PRs #92–#101 merged; `20-reconcile-w4` done. **PR #102** (backlog L134 + F91 + untrack `scripts/__pycache__/*.pyc`) is open: its auto-merge was refused by the permission classifier, so ask the user to merge it (or approve the merge) if it's still open.
4. Wave 5 (nodes 21–23) dispatched in session 5 as worktree subagents: 21 → branch `fix/hu-g9-mcp-config` (PR), 22 → branch `hu-upstream-drafts` (one commit adding `work/harness-unhobbling/upstream-reports.md`; cherry-pick it onto `work/harness-unhobbling`, no PR), 23 → `fix/hu-drift-check` (PR). For any node still `doing` with nothing reported: look on origin (`gh pr list --head <branch>`, `git ls-remote origin <branch>`); re-dispatch if nothing landed. Verify each on disk (diff, base, `Decision:` line, in-group files; for 23, re-run each new check against its planted bad case), write its Log, `plan.sh done`, then merge PRs after `gh pr checks <n> --watch --required`.
5. Then `24-reconcile-w5`. Wave 6: `25-file-upstream` is a person's step (the user files `upstream-reports.md`); `26-docs-accuracy` carries a long follow-up list in its Goal.
6. A19c in `test-session-loop-vscode.sh` counts drivers host-wide (L134): it fails whenever parallel agents run checks. Re-run alone before calling it a regression.

## Constraints already decided (do not re-litigate)

- **Vendor-neutral:** a rule a hook makes redundant only in some runtimes gets keep or move-to-adapter, never cut (`decisions.md`).
- **Fix PRs branch off `origin/main`**, one per group. The user authorized the agent (session 4) to push and merge this plan's PRs once their required checks pass (`gh pr checks <n> --watch --required`, then `gh pr merge <n> --merge`; auto-merge is off in this repo); plan state stays on `work/harness-unhobbling` and only the orchestrator writes it (`decisions.md`).
- **Docs must match the final state:** each fix updates its own docs; wave 6 runs a docs-accuracy pass.
- **Q1–Q8 answered, table approved:** `findings.md` → "User answers". Don't reopen.
- **Vendored skills:** fix through `workspace.patch` or upstream reports, never in place. Upstream filing is a person's step (node 25).
- STOP behaviour and thresholds stay until `work/budget-probe` reports.

## Do NOT reload

- `audit/*.md` and `findings/0[2-5]-*.md`: merged into `findings.md`. Open one only to check a specific row.
- `source-notes.md`. Don't fetch the video or post again.

## Position

<!-- plan:begin position -->
Position: plan 01-audit-and-trim, open, wave 5 of 7, done 20/29, doing 0, todo 9, blocked 0, dropped 0, sessions 3.
Frontier: 21-g9-mcp-config, 22-gv-upstream-drafts, 23-drift-check. Remaining: 9 of 29 — wave 5: 21-g9-mcp-config todo, 22-gv-upstream-drafts todo, 23-drift-check todo, 24-reconcile-w5 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/plans/01-audit-and-trim/plan.md` (board + Replans)
2. The frontier nodes' files
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
