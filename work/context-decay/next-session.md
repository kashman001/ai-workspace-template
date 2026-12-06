> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s22) — no agent-doable items remain; everything open is user-gated.**
Standing rule: everything must work on macOS, Linux and Windows (Windows = WSL).

Ask the user which to take (one question at a time):

1. Push local main (see Open items 1) — the user runs it.
2. Backlog **L121** (real WSL testing): add the GitHub Actions `windows-latest` +
   `Vampire/setup-wsl` job? Costs CI minutes (Windows bills 2×) — the user's call.
   If yes: run the suites from the WSL home and from a `/mnt/c` checkout with
   `core.autocrlf=true`.
3. A new focus for the work item, or close it.

Commit locally only. Never push, merge, or delete branches.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #21).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- L110–L120: done and tested (ledgers s18–s21).

## Open items (user-gated)

1. USER ACTION: push local main (`git push origin main:deliver/main-s16 && gh pr create --base main --head deliver/main-s16 --fill`).
2. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
3. Gemini live-response verification needs a user `GEMINI_API_KEY`.
4. Drift sweep WARN: TADR-0009 names the removed `scripts/hooks/rollover-clear-seed.sh` (ADR history — a person decides whether to annotate it).

## State snapshot

Branch `main`, ~22 commits ahead of origin/main, nothing pushed. Linux gate:
`scripts/linux-suites.sh <C.UTF-8|POSIX> [test-file ...]` (git-add new files first).

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first.
3. `git status -sb`, then ask the user the Mission question.
