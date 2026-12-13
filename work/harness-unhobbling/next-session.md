# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the drift lesson to this template for every runtime. Fix waves 3–5 are landed (PRs #92–#105 merged). What's left: merge PR #106, reconcile wave 6, and the closing review (wave 7).

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle every pending entry before the rest of START HERE. A pending `steer` overrides this list.
3. Waves 5 and 6 work is done: 24, 25, 26 done. Upstream issues filed (mp#1593–1597, addy#857–859; `upstream-reports.md`). Reproductions: `upstream-repros.md`. F94 reproduced on Haiku and was posted on mp#1593. F103 and F115 did not reproduce. F121 was inconclusive (Claude Code blocks `.husky/` writes).
4. **Open questions for the user** (asked in s6, unanswered at rollover):
   (a) PR #106 (docs-accuracy, node 26) is open and CI was running; node 26's Goal says the user merges it. Merge it, or authorize the agent to.
   (b) F103 mp#1594, F115 mp#1596, F121 mp#1597: comment "a test did not reproduce", close, or leave as filed?
   Then run `27-reconcile-w6`: verify #106 merged, apply (b), and check whether `docs/context-budget-explainer.html:190` "first actions" wording goes to node 28.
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
Position: plan 01-audit-and-trim, open, wave 6 of 7, done 26/29, doing 0, todo 3, blocked 0, dropped 0, sessions 4.
Frontier: 27-reconcile-w6. Remaining: 3 of 29 — wave 6: 27-reconcile-w6 todo.
<!-- plan:end position -->

## Read these, in order

1. `work/harness-unhobbling/plans/01-audit-and-trim/plan.md` (board)
2. Nodes `24-reconcile-w5.md`, `26-docs-accuracy.md`
3. `work/harness-unhobbling/decisions.md`
4. `work/harness-unhobbling/handoff.md` (top block)
