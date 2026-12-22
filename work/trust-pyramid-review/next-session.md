# Catchup prompt — Trust Pyramid Review (paste into a new agent session)

We're resuming trust-pyramid-review. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode): all of them read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers, never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

**First, if not done yet:** PRs #132 and #133 are MERGED, but the main
checkout isn't synced. Once the old supervisor (pid 90623) is stopped, run
`bash .tmp/sort-main-checkout.sh` from the main checkout. It refuses while a
supervisor is live, backs up to `.tmp/main-checkout-backup/`, pulls
`--ff-only`, then restores this item's newer files and the local-only
`work/README.md` rows. Commit those through a branch and PR.

Nothing left for an agent. PR #132 (audit cards) and PR #133 (the
`TF_SESSION_*` → `WORKSPACE_SESSION_*` rename, stacked on #132) are open and
waiting for the user to merge them. Once both are merged and pulled, the user
stops this chain's `session-loop.sh` and restarts it, because the old
supervisor still exports the old names (`docs/context-budget.md` →
"Migrating work items from the old scripts"). If review comments arrive on
#133, fix them in worktree `.claude/worktrees/session-prefix` (branch
`deliver/workspace-session-prefix`). Then close the item with `checkpoint`.

## Constraints already decided (do not re-litigate)

- The audit was research only. The rename is a separate, user-approved change.
- Never edit scripts in the main checkout: a live supervisor runs from it.
- Don't recommend what the template already has (`source-notes.md` →
  "Already in the template").
- The talk's numbers are the speaker's claims. Captions are machine-translated,
  so don't quote proper nouns from them.

## Read these first, in order

1. `work/trust-pyramid-review/README.md`
2. `work/trust-pyramid-review/findings.md`
3. `work/trust-pyramid-review/handoff.md` (top block)
