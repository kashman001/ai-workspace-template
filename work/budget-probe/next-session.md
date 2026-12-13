# Catchup prompt — Budget probe (paste into a new agent session)

We're resuming budget-probe. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

1. Read `work/harness-unhobbling/findings/05-budget-ledger.md` → "The cheapest probe that could tell".
2. Copy `.context-budget/context-ledger.jsonl` (git-ignored) into this directory as `ledger-snapshot-<date>.jsonl` and commit it. It's the only source of per-unit token deltas and has been lost once.
3. Create `probe-log.md` with one row per rollover: `item · session · signal@K · unit state · next unit forecast K · successor actual K`. Fill it from rollovers as they happen (any work item's), not from memory.
4. At ~20 rows, write the verdict here and in `handoff.md`.

## Constraints already decided (do not re-litigate)

- Thresholds (WARN 160K / STOP 200K) don't change in this item (TADR-0016).
- STOP behaviour stays "finish the atomic step, roll over, no ask" until this item reports (harness-unhobbling Q2).

## Read these first, in order

1. `work/budget-probe/README.md`
2. `work/budget-probe/handoff.md` (top block)
