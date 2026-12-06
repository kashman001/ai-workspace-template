> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s19) — hands-off allowed.** The user is away and said "keep working".
Standing rule: everything must work on macOS, Linux and Windows (Windows = WSL,
`docs/runbooks/dependencies.md`). Position: Linux portability pass, step 2 of 3 —
L110 and L111 done (s18); next is the 6 remaining Linux-only suite failures.

1. Diagnose and fix, test-first, each remaining Linux failure (bare `ubuntu:24.04`,
   no `USER`): `test-context-budget-registry.sh` (2), `test-inbox.sh` (2),
   `test-sync-vendored-skills.sh` (1, "pstack not synced"), and
   `test-check-workspace-structure.sh` W5 (POSIX locale only). Reproduce with
   `work/context-decay/linux-suites.sh <C.UTF-8|POSIX> [suite-glob]`, run from the
   repo root (Docker is up). Some failures may be container artifacts rather than
   real bugs. Decide which from evidence, and record each verdict.
2. Each fix needs a red test first, then green on macOS and on Linux under both
   locales. Add a backlog card per fix (next free L-ID after L111) and commit locally.
3. Then launcher open items 2 and 3 below.

**No human in the loop:** commit locally only. Never push, merge, or delete branches.
Leave questions for the user (e.g. "promote linux-suites.sh to scripts/?") in the
ledger and stop.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #18).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine: settled dead ends (`docs/operational-knowledge.md`).
- Copilot permission rules: settled (decisions.md s13–s17).
- VS Code `DUMB_ZONE` env leak: fixed by the user's relaunch (s18 verified).
- The L110/L111 fixes themselves: done and tested; see backlog archive.

## Open items

1. Remaining Linux failures (Mission step 1).
2. `session-loop.sh` silently ignores `--runtime` when a command is already staged.
3. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path.
4. USER ACTION: push local main (`git push origin main:deliver/main-s16 && gh pr create --base main --head deliver/main-s16 --fill`), user declined for now.
5. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
6. Gemini live-response verification needs a user `GEMINI_API_KEY`.
7. Backlog archive has two different cards both numbered L41 (pre-existing ID collision).

## State snapshot

Branch `main`, ahead of origin/main (L110 `bb6f2bb`, L111 `aa1e97b`, s18 rollover commit),
nothing pushed. Supervisor `session-loop.sh` pid 92029. `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE; change your own work to match, and the next launcher you write.
3. `git status -sb`, then Mission step 1, starting with `work/context-decay/linux-suites.sh C.UTF-8`.
