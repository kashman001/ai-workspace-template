# vendored-prompt-audit — prompt-audit of the vendored skills

**Status:** Superseded by work/harness-unhobbling (findings merged into its `findings.md`; audit copies in its `audit/`). Retired.

Created by: free session — user ran `/claude-api prompt-audit` on the vendored skills, saved to `audit/vendored.md`.

Governing skill(s): Claude Code bundled `claude-api` skill, subcommand `prompt-audit` (guide: `shared/prompt-audit.md` inside that skill).

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md` (session ledger, top block).

## What this is

Audit the vendored skills (those with a `Vendored from …` provenance comment, catalogued in `skills/vendored-skills.md`) for dated prompting patterns and stale workspace facts, against Claude Opus 5.5. Deliverables: report + proposed diff in `audit/vendored.md`. Propose only; edits land as `workspace.patch` hunks, never direct `SKILL.md` edits.

## Success criteria

Every vendored `SKILL.md` and reference file read in full (not just grepped), with any new findings merged into `audit/vendored.md`, and the report's coverage section updated to say so.

## Files

- `next-session.md` — forward launcher. REPLACED each rollover.
- `handoff.md` — session ledger, newest on top.
- `../../audit/vendored.md` — the deliverable.
