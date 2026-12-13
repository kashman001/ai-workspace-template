# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the video's drift lesson to this template, for every runtime (Claude Code, Codex, Copilot, Gemini, OpenCode). Findings are approved and the fix waves (3–7) are planned. What's left: land the fixes as small PRs, make drift detection recurring, check the docs match, review.

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle pending entries first. A pending `steer` overrides this list.
3. Wave 3 is in flight: nodes 09–13 are `doing`, dispatched in session 4 as worktree subagents, each opening a PR from `fix/hu-<group>` off `origin/main`. Find their PRs: `gh pr list --search 'head:fix/hu-' --state all`. For each node with a PR: write the Log lines into its node file, verify on disk (`gh pr diff`, re-run the checks it names), tick Acceptance, `scripts/plan.sh done <id>`. A node with no PR: re-dispatch it with the prompt shape in `handoff.md` (top block).
4. Then `14-reconcile-w3`: the user must have merged wave 3's PRs (ask if not). Pass G4's final step-6/silence behaviour and G5's canonical session-floor figure on to wave 4 (nodes 16, 18, 19 point at those Logs).
5. Dispatch wave 4 (nodes 15–19) the same way.

## Constraints already decided (do not re-litigate)

- **Vendor-neutral:** a rule a hook makes redundant only in some runtimes gets keep or move-to-adapter, never cut (`decisions.md`).
- **Fix PRs branch off `origin/main`**, one per group; the user merges; plan state stays on `work/harness-unhobbling` and only the orchestrator writes it (`decisions.md`).
- **Docs must match the final state:** each fix updates its own docs; wave 6 runs a docs-accuracy pass.
- **Q1–Q8 answered, table approved:** `findings.md` → "User answers". Don't reopen.
- **Vendored skills:** fix through `workspace.patch` or upstream reports, never in place. Upstream filing is a person's step (node 25).
- STOP behaviour and thresholds stay until `work/budget-probe` reports.

## Do NOT reload

- `audit/*.md` and `findings/0[2-5]-*.md`: merged into `findings.md`. Open one only to check a specific row.
- `source-notes.md`. Don't fetch the video or post again.

## Position

<!-- plan:begin position -->
Position: plan 01-audit-and-trim, open, wave 3 of 7, done 8/29, doing 5, todo 16, blocked 0, dropped 0, sessions 2.
Frontier: none (09-g1-context-md doing, 10-g4-scripts doing, 11-g5-context-budget-doc doing, 12-g3b-workspace-skills doing, 13-gv-vendored-local doing). Remaining: 21 of 29 — wave 3: 09-g1-context-md doing, 10-g4-scripts doing, 11-g5-context-budget-doc doing, 12-g3b-workspace-skills doing, 13-gv-vendored-local doing, 14-reconcile-w3 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/plans/01-audit-and-trim/plan.md` (board + Replans)
2. The frontier nodes' files
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
