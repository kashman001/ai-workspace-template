> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s20) — hands-off. The user is away and said the mode must NOT be
interactive:** roll over with `--loop-mode handsoff`, never `interactive`.
Standing rule: everything must work on macOS, Linux and Windows (Windows = WSL).
Position: Linux portability pass DONE (L110–L115). Agent-doable open items: 1 only.

1. Open item 1 below (L41 duplicate ID in the backlog archive): renumber the later
   card to the next free L-ID (L116), fix any references (`grep -rn 'L41' docs work`),
   commit locally.
2. If nothing agent-doable remains, end through `checkpoint` (stop door); leave
   the user-gated items listed in the ledger.

**No human in the loop:** commit locally only. Never push, merge, or delete branches.
Leave questions for the user in the ledger and stop.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #19).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth: settled dead ends (`docs/operational-knowledge.md`).
- Copilot permission rules: settled (decisions.md s13–s17).
- Linux failures L110–L115: fixed and tested; root-only failures (registry T20g, inbox
  I3r/I3s) are container artifacts — `linux-suites.sh` runs as non-root now.

## Open items

1. Backlog archive has two different cards both numbered L41 (pre-existing ID collision).
2. QUESTION for user: promote `work/context-decay/linux-suites.sh` to `scripts/`?
3. USER ACTION: push local main (`git push origin main:deliver/main-s16 && gh pr create --base main --head deliver/main-s16 --fill`).
4. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
5. Gemini live-response verification needs a user `GEMINI_API_KEY`.

## State snapshot

Branch `main`, ahead of origin/main (s18–s19 commits incl. L112–L115), nothing pushed.
Supervisor `session-loop.sh` pid 92029. `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE; change your own work to match, and the next launcher you write.
3. `git status -sb`, then Mission step 1.
