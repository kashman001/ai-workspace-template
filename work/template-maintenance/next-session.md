# Catchup prompt — template-maintenance (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Provenance lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<< — First actions

**Mission.** None in flight: L138 (PR #110) and L139 (PR #111) are done. Ask the user
which template backlog card to take next (`docs/template-workspace-backlog.html`, Open cards).

1. `scripts/context-budget.sh register --project template-maintenance`
2. `scripts/inbox.sh list --project template-maintenance`; handle pending entries first.
3. If PR #111 is still open: check CI (`gh pr checks 111`) and confirm it with the user
   before merging; then remove worktrees `../l138` and `../l139`.

## Read these, in order

1. `work/template-maintenance/handoff.md` — top block only.

## Do NOT reload

- `work/harness-unhobbling/`: closed (TADR-0017).
- Vendored skills: never edit in place; `sync-vendored-skills.sh` overwrites edits.

## State snapshot

- `main` = origin/main after PR #110 (and #111 once merged). Untracked, not this item's:
  `work/harness-audit-scripts/`, `work/vendored-prompt-audit/`.
