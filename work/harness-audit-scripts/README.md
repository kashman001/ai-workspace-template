# Harness audit of scripts/ — finish the `/claude-api harness-audit` report

**Status:** Superseded by work/harness-unhobbling (findings merged into its `findings.md`; audit copies in its `audit/`). Retired.

Created by: free session — the audit hit the context-budget STOP before every step of the guide ran

Governing skill(s): `claude-api` (subcommand `harness-audit`; guide `shared/harness-audit.md` in the bundled skill).

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

An audit of the Claude Code harness in `scripts/` (session loop, launcher,
context-budget measurer and hooks, fleet dispatch contract) against
`claude-opus-5-5`, following the claude-api harness-audit guide. Session 1
produced `audit/harness.md` (7 findings, one proposed hunk). This item finishes
the steps it skipped and updates that report. Report and proposed diff only —
no harness edits unless the user asks.

## Success criteria

- `audit/harness.md` reflects all of the guide's steps (0–7). Git provenance comes from the guide's fixed git commands; files that were only skimmed have been read in full; transcript evidence is included, or the report says why it is absent.
- Every finding has a provenance line backed by git history or a recorded source. "Unknown - lookup skipped" stays only where git genuinely has no record.
- The proposed hunk has been checked against the code it touches (`rec_q`/`REC_JSON` on the `--emit` path; whether `scripts/tests/test-launch-next-session.sh` asserts the exact prompt).
- Nothing outside `audit/` and this work item is changed.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
- Deliverable lives outside: `audit/harness.md`.
