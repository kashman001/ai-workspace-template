# Docs prompt audit — dated-pattern audit of `docs/` (minus `docs/archive/`)

**Status:** Superseded by work/harness-unhobbling (findings merged into its `findings.md`; audit copies in its `audit/`). Retired.

Created by: free session — the `/claude-api prompt-audit` run on `docs/` hit context STOP mid-audit.

Governing skill(s): `claude-api` subcommand `prompt-audit` (guide: the skill's `shared/prompt-audit.md`).

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

A prompt audit of every file under `docs/` except `docs/archive/`, against
Claude Opus 5.5, saved to `audit/docs.md`. The deliverables are the audit report and a
proposed diff. Nothing is applied to the docs unless the user asks.

## Success criteria

`audit/docs.md` covers every in-scope file (no "Not yet audited" list left),
drops the PARTIAL banner, and carries one proposed hunk per high- or medium-confidence finding.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
- `../../audit/docs.md` — the deliverable (report + proposed diff).
