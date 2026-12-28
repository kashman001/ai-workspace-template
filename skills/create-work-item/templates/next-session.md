# Catchup prompt — <Project> (paste into a new agent session)

We're resuming <project>. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

<The current objective and the concrete next actions (a short numbered todo).>

## Constraints already decided (do not re-litigate)

<One-liners + pointers, added as decisions are made.>

## Read these first, in order

1. `work/<project>/README.md`
2. `work/<project>/handoff.md` (top block)
