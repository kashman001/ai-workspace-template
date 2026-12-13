# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the drift lesson to this template for every runtime. Fix waves 3–5 are landed (PRs #92–#104 merged). What's left: reconcile wave 5 (plus one G9 follow-up PR), the docs-accuracy pass, the user's upstream filing, and the closing review.

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle every pending entry before the rest of START HERE. A pending `steer` overrides this list.
3. `24-reconcile-w5` is **doing** (session 6). Everything is done except the merge: the G9 follow-up PR #105 passed CI (run-checks, secret-scan), and #103/#104 are merged. If #105 is still open (`gh pr view 105 --json state`), it needs the user's merge: the session-6 agent's `gh pr merge 105 --merge` was refused by the auto-mode classifier. Once it is merged, tick node 24's three Acceptance boxes, log the merge, then `scripts/plan.sh check`, `scripts/plan.sh done 24-reconcile-w5 --project=harness-unhobbling`, `scripts/plan.sh sync --project=harness-unhobbling`.
4. Then wave 6: `25-file-upstream` is the user's step (they file from `upstream-reports.md`; ask in the launcher, don't block on it). Dispatch `26-docs-accuracy` (its Goal lists every stale doc from waves 3–5).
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
Position: plan 01-audit-and-trim, open, wave 5 of 7, done 23/29, doing 0, todo 6, blocked 0, dropped 0, sessions 3.
Frontier: 24-reconcile-w5. Remaining: 6 of 29 — wave 5: 24-reconcile-w5 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/plans/01-audit-and-trim/plan.md` (board)
2. Nodes `24-reconcile-w5.md`, `26-docs-accuracy.md`
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
