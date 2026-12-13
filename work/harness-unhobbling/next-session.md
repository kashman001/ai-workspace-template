# Catchup prompt — harness-unhobbling (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Apply Anthropic's "Unhobbling agent harnesses" guidance and the drift lesson to this template for every runtime. **Complete:** plan `01-audit-and-trim` is closed (29/29). Every fix, the docs pass, the review and its fixes, and the upstream filing are done (PRs #92–#109 merged).

## >>> START HERE <<< — First actions

1. `scripts/context-budget.sh register --project harness-unhobbling`
2. `scripts/inbox.sh list --project harness-unhobbling`; handle every pending entry. A pending `steer` overrides this list.
3. Nothing else is queued. If the user starts new work here, open a new plan or work item. The follow-ups (backlog L138: START HERE heading check; L139: doc-review lens isolation without subagents) are template backlog cards, not this item's.

## Constraints already decided (do not re-litigate)

- Vendor-neutral trims: TADR-0017.
- STOP behaviour and thresholds stay until `work/budget-probe` reports.
- F103, F115 and F121 stay as filed upstream with no repro comment.

## Do NOT reload

- `audit/*.md`, `findings/`, `source-notes.md`, `upstream-reports.md`, `upstream-repros.md`: done.

## State snapshot

Branch `work/harness-unhobbling` (committed; holds only plan state, behind `main`). No worktrees or processes left. Untracked, not this item's: `scripts/__pycache__/*.pyc`, `work/harness-audit-scripts/`, `work/vendored-prompt-audit/`.

## Position

<!-- plan:begin position -->
Position: plan 01-audit-and-trim, closed, wave 7 of 7, done 29/29, doing 0, todo 0, blocked 0, dropped 0, sessions 5.
Frontier: none. Remaining: 0 of 29.
<!-- plan:end position -->
