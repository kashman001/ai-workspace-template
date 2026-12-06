> **This file is the LAUNCHER.** Replaced at each rollover.

# Next Session — v9d-chain-probe

## Mission

This is a **probe session**: do no other work. Thresholds are set very low on
purpose, so you are already past STOP.

## Ledger

Session 7 · Copilot CLI · probe rollover.

## First actions

1. `scripts/context-budget.sh check` — expect STOP.
2. Roll over at once per `skills/session-rollover/SKILL.md`, hands-off
   (`--loop-mode handsoff --loop-reason "V9d probe"`). The new launcher keeps
   this exact Mission and First actions text; only the ledger block is new
   (one line: session number, runtime, "probe rollover").
3. End your turn. Do not ask the user anything.
