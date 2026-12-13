# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the drift lesson to this template for every runtime. Every fix, the docs-accuracy pass and the upstream filing are landed (PRs #92–#106 merged; issues filed). What's left is wave 7: review the plan's whole change, fix blockers in one PR, and close the plan.

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle every pending entry before the rest of START HERE. A pending `steer` overrides this list; change your own work to match, and the next launcher you write.
3. Run `28-review` (`scripts/plan.sh start 28-review --project=harness-unhobbling`): its Goal says code-review over `origin/main` since `f8e3e64`, restricted to the `fix/hu-*` PRs (#92–#106), with spec `findings.md` + `decisions.md`. A subagent is fine for the review itself. Also fix `docs/context-budget-explainer.html:190` ("START HERE, first actions, …") if it reads as stale. Blockers: one fix PR off `origin/main` on `fix/hu-review`.
4. Merging: the user authorized the agent to merge this plan's fix PRs after `gh pr checks <n> --watch --required` (sessions 4 and 6). The auto-mode classifier has still refused `gh pr merge` without in-session permission. If it refuses, ask the user to approve that call; don't route around it.
5. Then `29-reconcile-w7` (the final reconcile): verify, then `plan.sh done`, then `sync`. The plan closes. Then `checkpoint` (the stop door), not a rollover, unless work remains.
6. If the session hits WARN, roll over without asking (`ROLLOVER_RELAUNCH=auto`).

## Constraints already decided (do not re-litigate)

- **Vendor-neutral:** a rule a hook makes redundant only in some runtimes gets keep or move-to-adapter, never cut.
- **Fix PRs branch off `origin/main`**; plan state stays on `work/harness-unhobbling`, written only by the orchestrator.
- **Vendored skills:** fix through `workspace.patch` or upstream reports, never in place.
- **Upstream:** F103, F115 and F121 stay as filed with no repro comment (user, s6). F94's repro is posted.
- STOP behaviour and thresholds stay until `work/budget-probe` reports.

## Do NOT reload

- `audit/*.md`, `findings/0[2-5]-*.md`, `source-notes.md`: merged into `findings.md`.
- `upstream-reports.md`, `upstream-repros.md`: done (filed; repro results recorded).
- Node Logs of waves 1–6 beyond what node 28 needs.
- A19c failures in `test-session-loop-vscode.sh` under parallel agents: a host-wide count (backlog L134). Re-run alone.

## State snapshot

Branch `work/harness-unhobbling` (committed). origin/main at 5505b92. Untracked, not this item's: `scripts/__pycache__/*.pyc`, `work/harness-audit-scripts/`, `work/vendored-prompt-audit/`. No processes running.

## Position

<!-- plan:begin position -->
Position: plan 01-audit-and-trim, open, wave 7 of 7, done 27/29, doing 0, todo 2, blocked 0, dropped 0, sessions 4.
Frontier: 28-review. Remaining: 2 of 29 — wave 7: 28-review todo, 29-reconcile-w7 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/plans/01-audit-and-trim/plan.md` (board)
2. Nodes `28-review.md`, `29-reconcile-w7.md`
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
