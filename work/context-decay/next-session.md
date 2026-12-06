> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s23) — the PR #78 review is done** (s22: 11 fixed, #8 pushed back, all 12
threads answered; branch `deliver/main-s21` head `107e4dc`). Standing rule: macOS, Linux and
Windows (= WSL). Locally run only the suites a change warrants; CI runs the full set.

1. Check CI on PR #78 (`gh pr checks 78`) and any new review comments
   (`gh api repos/kashman001/ai-workspace-template/pulls/78/comments`). Fix test-first;
   pushing `deliver/main-s21` is authorized (`git push origin main:refs/heads/deliver/main-s21`).
2. Ask the user: L121 (real-WSL CI job — cost is their call) or a new focus.

Never push `main`, merge, or delete branches.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #22).

## Do NOT reload

- `pr78-review.md` (done), `plan-snapshot-tool.md`, `context-decay-spec.md`,
  `docs/archive/context-budget-design.html`, `trim-estimates.md` — reference only.
- L110–L125: done and tested.

## Open items (user-gated)

1. USER ACTION: review and merge PR #78.
2. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
3. Gemini live-response verification needs a user `GEMINI_API_KEY`.
4. Drift sweep WARN: TADR-0009 names the removed `scripts/hooks/rollover-clear-seed.sh` (a person decides).
5. #7 WSL settings target is stub-tested only — verify on a real WSL host when one is available.

## State snapshot

Branch `main` = `deliver/main-s21` + rollover work commits. Linux gate:
`scripts/linux-suites.sh <C.UTF-8|POSIX> <test-file> ...` (list files literally — zsh does not
split `$VAR`; git-add new files first).

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first.
3. `git status -sb`, then step 1 of the Mission.
