# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the video's drift lesson to this template, for every runtime (Claude Code, Codex, Copilot, Gemini, OpenCode). Findings are approved and the fix waves (3–7) are planned. What's left: land the fixes as small PRs, make drift detection recurring, check the docs match, review.

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle pending entries first. A pending `steer` overrides this list.
3. Wave 3 work is done: nodes 09–13 `done`, PRs #92–#95 merged; #96 (G4) was set to merge once its required checks passed — confirm `gh pr view 96`; if it failed, fix on `fix/hu-g4-scripts` and merge. Clean up the five `.claude/worktrees/agent-*` worktrees and their `worktree-agent-*` branches (the fix branches are on origin).
4. Then `14-reconcile-w3`: wave 3's PRs merged. Known host failures, not regressions: `check-dependencies` (no gitleaks/hooksPath here) and `test-session-loop-vscode` A19c (fails on clean origin/main too) — re-run A19c once alone. Apply `plan.sh note` items. Pass G4's final step-6/silence behaviour and G5's canonical session-floor figure on to wave 4 (nodes 16, 18, 19 point at those Logs).
5. Dispatch wave 4 (nodes 15–19) the same way.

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
Position: plan 01-audit-and-trim, open, wave 4 of 7, done 14/29, doing 0, todo 15, blocked 0, dropped 0, sessions 3.
Frontier: 15-g2-wrappers, 16-g3a-lifecycle-skills, 17-g6-structure-docs, 18-g7-ops-knowledge, 19-g8-plans-ceremony-zoom. Remaining: 15 of 29 — wave 4: 15-g2-wrappers todo, 16-g3a-lifecycle-skills todo, 17-g6-structure-docs todo, 18-g7-ops-knowledge todo, 19-g8-plans-ceremony-zoom todo, 20-reconcile-w4 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/plans/01-audit-and-trim/plan.md` (board + Replans)
2. The frontier nodes' files
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
