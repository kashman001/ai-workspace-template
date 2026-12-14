# Catchup prompt — Machine-switch sync (paste into a new agent session)

We're resuming machine-switch-sync. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

All code work happens in the worktree
`.claude/worktrees/machine-switch-sync` (branch `feat/machine-switch-sync`, 4 commits on
`origin/main` @ 5505b92). Tasks 1–4 of the plan are complete (ledger below).

1. `scripts/context-budget.sh register --project machine-switch-sync` (from the main checkout).
2. Final whole-branch review per `superpowers:executing-plans` → "Final Review": in the
   worktree run `<superpowers>/skills/subagent-driven-development/scripts/review-package
   <plan> $(git merge-base origin/main HEAD) HEAD`; dispatch a fresh reviewer on the most
   capable model with `superpowers:requesting-code-review`'s code-reviewer.md, the plan's
   Review Focus verbatim, and the execution ledger's `Ruling:` lines.
3. One fix pass, test-first, for Critical/Important; minors → ledger as deferred.
4. Full macOS `scripts/run-checks.sh` + `scripts/linux-suites.sh` (C.UTF-8, POSIX) on the branch.
5. `superpowers:finishing-a-development-branch`; final message lists "Rulings I made" and
   "Deferred minors". Then delete the worktree's `.superpowers/sdd/2026-12-13-machine-switch-sync/`.

Reviewer soft spots to check: dirty-`work/` warning is skipped on early exits
(offline/no upstream); `register` now fetches at every session start (~5s bound, no
`timeout(1)` on macOS).

## Constraints already decided (do not re-litigate)

- One shared `work/<item>/`; no per-user/per-machine dirs (they fork the item).
- Sessions never push or pull; the user pushes. Never push this branch or `main`.
- Windows = WSL only; the fetch never prompts (`GIT_TERMINAL_PROMPT=0`, `GCM_INTERACTIVE=never`).
- sync-check gets the session's own checkout (`$PWD`), not `WORKSPACE_ROOT`.
- `check-dependencies.sh` fails identically on origin/main — pre-existing, report it.

## Read these first, in order

1. `work/machine-switch-sync/README.md`
2. `work/machine-switch-sync/handoff.md` (top block)
3. In the worktree: `docs/superpowers/specs/2026-12-13-machine-switch-sync-design.md`,
   `docs/superpowers/plans/2026-12-13-machine-switch-sync.md`,
   `.superpowers/sdd/2026-12-13-machine-switch-sync/progress.md` (git-ignored ledger)
