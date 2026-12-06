> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s21) — hands-off; roll over with `--loop-mode handsoff`.**
Standing rule: everything must work on macOS, Linux and Windows (Windows = WSL).
Position: 2 agent-doable items, both user-requested at the s20 rollover.

1. `.gitattributes`: add `*.sh text eol=lf` (plus any other shebang'd script
   types under `scripts/`, e.g. `*.py`) so a Windows-side checkout cannot give
   scripts CRLF line endings. Test-first if a check fits (e.g. the structure
   check fails when a tracked `*.sh` lacks the rule — judge by cost). Backlog card.
2. Backlog card (open, not resolved) for real WSL testing. Options, recommend #1:
   (1) GitHub Actions `windows-latest` + `Vampire/setup-wsl`, suites run inside
   Ubuntu-on-WSL — needs CI minutes; (2) a Windows 11 VM on the Mac (Parallels/UTM)
   for manual runs. What a Linux container cannot cover: `/mnt/c` drvfs
   (case-insensitive, symlink/permission quirks, slow), CRLF via `core.autocrlf`,
   Windows interop (`code`, `clip.exe`, separate Windows home). Card only — do not
   add the CI workflow (cost is the user's call).
3. Then end through `checkpoint` (stop door).

**No human in the loop:** commit locally only. Never push, merge, or delete branches.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #20).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth, Copilot permission rules, Linux failures L110–L115: settled.
- L116–L119: done and tested (ledger s20).

## Open items (user-gated)

1. USER ACTION: push local main (`git push origin main:deliver/main-s16 && gh pr create --base main --head deliver/main-s16 --fill`).
2. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
3. Gemini live-response verification needs a user `GEMINI_API_KEY`.

## State snapshot

Branch `main`, ~21 commits ahead of origin/main, nothing pushed. Supervisor
`session-loop.sh` pid 92029. No `.interactive`/`.hands-off` marker. Linux gate:
`scripts/linux-suites.sh <C.UTF-8|POSIX> [test-file ...]` (git-add new files first).

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE; change your own work to match, and the next launcher you write.
3. `git status -sb`, then Mission step 1.
