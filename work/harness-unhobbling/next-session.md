# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the drift lesson to this template for every runtime. Fix waves 3–5 are landed (PRs #92–#105 merged). What's left: the docs-accuracy pass, the user's upstream filing, and the closing review.

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle every pending entry before the rest of START HERE. A pending `steer` overrides this list.
3. Wave 5 is closed (24 done; PRs #103–#105 merged). `26-docs-accuracy` is **doing**: session 6 dispatched it to a subagent on branch `fix/hu-docs-accuracy`. If its Log has no PR URL, check `gh pr list --head fix/hu-docs-accuracy`; verify the PR diff, then log it on the node. Its Goal says the user merges that PR.
4. **Question for the user (node 25, hitl):** file the upstream drafts in `work/harness-unhobbling/upstream-reports.md` (the ones marked "File? yes": F94, F103, F110, F111, F115, F118, F121, F122), or tell the agent which to file with `gh issue create`, one approval per repo. Answer with `scripts/plan.sh done 25-file-upstream --by human --project=harness-unhobbling`, or `drop` with a reason. Don't block on it; `27-reconcile-w6` needs it.
5. If the session hits WARN, roll over without asking: `ROLLOVER_RELAUNCH=auto` is set in this item's `context-budget.env` (user's standing instruction).

## Constraints already decided (do not re-litigate)

- **Vendor-neutral:** a rule a hook makes redundant only in some runtimes gets keep or move-to-adapter, never cut (`decisions.md`).
- **Fix PRs branch off `origin/main`**, one per group; the agent merges them once required checks pass (user authorization, session 4). Plan state stays on `work/harness-unhobbling`; only the orchestrator writes it.
- **Docs must match the final state:** wave 6 runs the docs-accuracy pass.
- **Q1–Q8 answered:** `findings.md` → "User answers". Don't reopen.
- **Vendored skills:** fix through `workspace.patch` or upstream reports, never in place.
- STOP behaviour and thresholds stay until `work/budget-probe` reports.

## Do NOT reload

- `audit/*.md`, `findings/0[2-5]-*.md`, `source-notes.md`: merged into `findings.md`.
- Wave 3–5 node Logs beyond what node 24/26 Goals point at.
- A19c failures in `test-session-loop-vscode.sh` under parallel agents: host-wide count (backlog L134), not a regression — re-run alone.

## Position

<!-- plan:begin position -->
Position: plan 01-audit-and-trim, open, wave 6 of 7, done 24/29, doing 0, todo 5, blocked 0, dropped 0, sessions 4.
Frontier: 25-file-upstream, 26-docs-accuracy. Remaining: 5 of 29 — wave 6: 25-file-upstream todo, 26-docs-accuracy todo, 27-reconcile-w6 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/plans/01-audit-and-trim/plan.md` (board)
2. Nodes `24-reconcile-w5.md`, `26-docs-accuracy.md`
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
