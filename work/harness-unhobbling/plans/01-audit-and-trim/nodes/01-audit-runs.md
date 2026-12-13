---
id: 01-audit-runs
title: User runs the Claude Code audits per zone and saves the output
status: done
kind: hitl
wave: 1
blocked_by: []
sessions: [1]
---

## Goal

Only a person can do this: `/doctor prompt-audit` is a slash command the user types (run `claude update` first). Run one audit per zone from the workspace root, in parallel sessions if you like, and save each output verbatim to `work/harness-unhobbling/audit/<zone>.md`:

| Zone | Scope to give the audit | Output file |
|---|---|---|
| core | `CONTEXT.md` and `.claude/` (commands, agents, hooks, settings) | `audit/core.md` |
| skills | `skills/`, excluding the vendored ones listed in `skills/vendored-skills.md` | `audit/skills.md` |
| vendored | the vendored skills only (report only, upstream owns them) | `audit/vendored.md` |
| docs | `docs/`, excluding `docs/archive/` and the backlog HTML | `audit/docs.md` |
| harness | `scripts/` via `/claude-api harness-audit` (prompts the session loop, launcher and rollover build) | `audit/harness.md` |

If `/doctor prompt-audit` takes no scope argument, say the scope in the prompt or start it from a narrower directory, and note which one you used at the top of the file.

Answer: `scripts/plan.sh done 01-audit-runs --by human --project=harness-unhobbling`, or `drop` with a reason (wave 1 can still reconcile on the manual passes alone).

## Acceptance

- [ ] `audit/core.md`, `audit/skills.md`, `audit/vendored.md`, `audit/docs.md`, `audit/harness.md` exist, each with the scope used at the top
- [ ] Any zone not run is named here with the reason

## Log
- s1 · started, tier frontier unavailable (no runtime; session model)
- human · done
