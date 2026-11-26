# Catchup prompt — Concurrent Sessions (paste into a new agent session)

We're resuming concurrent-sessions. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## Mission

The spec (S1–S12) is implemented: tickets 01–05 are done. What remains is
proving it end to end and closing the item.

## First actions (START HERE)

1. `scripts/context-budget.sh register --project concurrent-sessions`.
2. Run `scripts/inbox.sh list --project concurrent-sessions`; handle every
   pending entry before the rest of START HERE (a pending `steer` overrides
   it). Close each with `inbox.sh done|decline` and name it in the ledger's
   `Inbox:` line.
3. **Live helper trial, attempt 2 — the user is at a terminal** (s7: code
   review done; attempt 1 failed on setup, see ledger block 7). The loop's
   children are interactive `claude` TUIs, so the user runs the loop and this
   session does the helper side. First confirm the user is ready.
   - **Sandbox** in a durable path, never the scratchpad (temp cleanup wiped
     s7's): `SB=~/Developer/experiments/cs-trial-ws`; remove any old copy,
     `mkdir -p $SB && git archive HEAD | tar -x -C $SB`, set
     `ROLLOVER_RELAUNCH=auto` in `$SB/context-budget.env`.
   - Add `work/trial/`: a README, a `handoff.md` holding only a title line, and
     a launcher whose First actions are:
     1. `register --project trial`;
     2. the inbox step, copied from step 2 above;
     3. **"Ask the user to type `go`; wait for it"**: this gate is the helper's
        window, since attempt 1's child finished in 58s;
     4. write and commit `round-1.md`;
     5. a hands-off rollover whose successor keeps steps 1–2, writes and
        commits `round-2.md`, and ends via `checkpoint`.
   - Then `git -C $SB init`, commit, and `scripts/inbox.sh helper trial` (all
     with `TF_*` unset).
   - The user runs, in a fresh terminal:
     `cd ~/Developer/experiments/cs-trial-ws && scripts/session-loop.sh trial --max-sessions 2 --min-lifetime 0`.
   - While child #1 waits at `go`, run these from
     `$SB/.worktrees/helper-trial`, with the four `TF_SESSION_*` variables
     unset (this session carries its own pair):
     - `scripts/context-budget.sh register --project trial` is refused with
       `reason=supervised`;
     - `scripts/inbox.sh add --project trial --kind steer "Before round 2,
       create work/trial/steered.md containing 'steer received'"` lands in
       `$SB/work/trial/inbox/`.
   - Then the user types `go`. Check that `$SB/work/trial/.session-loop.log`
     shows `inbox pending=1` before #2, and that child #2 writes `steered.md`,
     closes the entry into `inbox/done/` and names it in its `Inbox:` line.
   - Record results in the ledger; file any defect under `issues/`; delete
     `$SB` afterwards.
4. Later, only if the user asks: L105 (`test-jev.sh` stub timeout,
   `diagnosing-bugs`), L97 (revisit now that R1 is settled).
5. When the trial is clean: README success criteria, close the item, and
   offer to merge `work/concurrent-sessions-and-board` into `main` locally.

## Constraints already decided (do not re-litigate)

- Everything in `decisions.md`, and the deviations recorded in each ticket's
  `## Comments`.
- Probes and tests that exercise the session scripts run in a `git init`
  copy, never a worktree.
- Markdown is the source of truth; HTML twins are reading copies.
- Don't push; merging/pushing `main` is the user's call.

## Do NOT reload

- `research.md`, `external-reviews/`, `input-external-tools-review.md`.
- `issues/` — all done; read a ticket's Comments only if a question needs it.

## State snapshot

- Branch `work/concurrent-sessions-and-board`, clean after the s7 rollover commit.
- Full `run-checks.sh` at s6: 46/47 (pre-existing L105). s7 suites: inbox 111/0, registry 306/0.

## Read these first, in order

1. `work/concurrent-sessions/handoff.md` (top block only)
2. `docs/inbox.md`
3. `work/concurrent-sessions/spec.md`
