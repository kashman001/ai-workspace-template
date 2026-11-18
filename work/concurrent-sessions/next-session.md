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
3. **Live helper trial — needs the user at a terminal** (code review is done,
   s7). The loop's children are interactive `claude` TUIs, so the user runs
   `session-loop.sh`; this session does the helper side. Interactive session:
   ask the user whether they are at a terminal now; if not, checkpoint.
   Sandbox (rebuild; s7's was in scratchpad):
   `git archive HEAD | tar -x -C <SB>`, set `ROLLOVER_RELAUNCH=auto` in
   `<SB>/context-budget.env`, add `work/trial/` (README, a stub `handoff.md`,
   a launcher: register → inbox step → write+commit `round-1.md` → hands-off
   rollover whose successor writes `round-2.md` and checkpoints), `git init`
   + commit, then `scripts/inbox.sh helper trial`. User runs, in a fresh
   terminal: `cd <SB> && scripts/session-loop.sh trial --max-sessions 2`.
   Once child #1 is past its inbox step, run these from
   `<SB>/.worktrees/helper-trial` with `TF_*` unset (this session may itself
   carry the pair):
   - `register --project trial` is refused with `reason=supervised`;
   - `inbox.sh add --kind steer` lands in `<SB>/work/trial/inbox/`;
   - `.session-loop.log` shows `inbox pending=1`;
   - child #2 closes the entry and names it in its `Inbox:` line.
   Record the results in the ledger; file any defect under `issues/`.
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

- Branch `work/concurrent-sessions-and-board`, clean after the s6 rollover commit.
- Full `run-checks.sh` at s6: 46/47 (pre-existing L105). s7 suites: inbox 111/0, registry 306/0.

## Read these first, in order

1. `work/concurrent-sessions/handoff.md` (top block only)
2. `docs/inbox.md`
3. `work/concurrent-sessions/spec.md`
