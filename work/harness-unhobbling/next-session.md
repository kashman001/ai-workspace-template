# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the video's drift lesson to this template, in a way that holds for every runtime (Claude Code, Codex, Copilot, Gemini, OpenCode). The findings are approved. What's left: build the fix waves from them, land the fixes as small PRs, make drift detection recurring, then make sure the docs match the workspace's final state.

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`, and handle every pending entry first. A pending `steer` overrides this list.
3. Run `08-reconcile-w2` (plans skill → "Run a reconcile node" + "Replan"; `replan: structural`). Its node file has the full instructions:
   - Wave 3: one fix node per group G1–G9 + GV from `findings.md` → "Fix groups", applying the "User answers". Each node's Acceptance includes updating the docs for its change, and each lands as a small PR with a `Decision:` trailer.
   - Also in wave 3: a recurring drift-check node (including Q5's wrapper check).
   - Then a docs-accuracy wave, then the code-review wave.
   - Create the budget-probe work item (Q2).
4. Retire the audit-session leftovers (the user approved): mark `work/docs-prompt-audit`, `work/harness-audit-scripts` and `work/vendored-prompt-audit` superseded, remove the root `audit/` copies (the originals are in `work/harness-unhobbling/audit/`), and move local commit b62ef3a off `main`. Show the user before deleting anything.
5. Dispatch wave-3 nodes as parallel subagents. Groups never share a file. Backlog-card updates are applied one at a time at the reconcile.

## Constraints already decided (do not re-litigate)

- **Vendor-neutral:** a rule a hook makes redundant only in some runtimes gets keep or move-to-adapter, never cut (`decisions.md`).
- **Docs must match the final state:** each fix updates its own docs, and a dedicated docs-accuracy wave runs before code review (`decisions.md`).
- **Q1–Q8 answered, the rest of the table approved:** `findings.md` → "User answers". Don't reopen them.
- **Vendored skills:** fix through `workspace.patch` files or upstream reports, never in place. F94 (setup-matt-pocock-skills renaming CONTEXT.md) comes first.
- STOP behaviour and thresholds stay as they are until the budget probe reports.

## Do NOT reload

- `audit/*.md` and `findings/0[2-5]-*.md`: already merged into `findings.md`. Open one only to check a specific row.
- `source-notes.md` once you know the nine anti-patterns. Don't fetch the video or post again.

## State snapshot

- Branch `work/harness-unhobbling` (this item committed); `main` has unpushed local commit b62ef3a from the audit sessions.
- The plan is at wave 2; frontier: `08-reconcile-w2`.

## Position

<!-- plan:begin position -->
Position: plan 01-audit-and-trim, open, wave 3 of 7, done 8/29, doing 5, todo 16, blocked 0, dropped 0, sessions 2.
Frontier: none (09-g1-context-md doing, 10-g4-scripts doing, 11-g5-context-budget-doc doing, 12-g3b-workspace-skills doing, 13-gv-vendored-local doing). Remaining: 21 of 29 — wave 3: 09-g1-context-md doing, 10-g4-scripts doing, 11-g5-context-budget-doc doing, 12-g3b-workspace-skills doing, 13-gv-vendored-local doing, 14-reconcile-w3 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/findings.md` (User answers + Fix groups first)
2. `work/harness-unhobbling/plans/01-audit-and-trim/nodes/08-reconcile-w2.md`
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
