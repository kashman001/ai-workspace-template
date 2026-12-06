> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s22) — address the Sourcery review on PR #78.** The user asked for it at the end of s21.
Standing rule: everything must work on macOS, Linux and Windows (Windows = WSL).

1. Work through `work/context-decay/pr78-review.md` (12 findings already triaged: 10 to fix,
   #11 trivial, #8 to push back on with evidence). Test-first; push each fix to
   `deliver/main-s21` (the user asked for the PR, so pushing that branch is authorized;
   never push `main`), then reply in each review thread.
2. Then ask the user about L121 (WSL CI job, cost) or a new focus.

Never push `main`, merge, or delete branches.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #21).
3. `pr78-review.md`.

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- L110–L120: done and tested (ledgers s18–s21).

## Open items (user-gated)

1. USER ACTION: review and merge PR #78.
2. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
3. Gemini live-response verification needs a user `GEMINI_API_KEY`.
4. Drift sweep WARN: TADR-0009 names the removed `scripts/hooks/rollover-clear-seed.sh` (ADR history — a person decides whether to annotate it).

## State snapshot

Branch `main`, delivered as PR #78 (`deliver/main-s21`), not yet merged. Linux gate:
`scripts/linux-suites.sh <C.UTF-8|POSIX> [test-file ...]` (git-add new files first).

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first.
3. `git status -sb`, then ask the user the Mission question.
