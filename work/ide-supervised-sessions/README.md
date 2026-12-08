# ide-supervised-sessions — run supervised session chains in an IDE chat agent (Copilot Chat in VS Code first)

**Status:** Closed 2026-12-08 (s5). Supervised VS Code chains ship for local windows (PR #86, #87); remote windows unsupported. Dev Container hooks bug filed upstream as microsoft/vscode#352656. Untested: L3–L9, Linux desktop, WSL, SSH.
Created by: `work/context-decay` (closed s23) — the user's next focus after the context-budget work
Governing skill(s): `grill-with-docs` for scope; `tdd` for any build.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

`scripts/session-loop.sh` runs a chain of rollover sessions unattended, but only for CLI
runtimes (Claude Code, Codex and Copilot CLI are verified supervised). IDE chat agents
such as Copilot Chat agent mode in VS Code are attended-only: a person starts each
session and carries out the rollover. This item works out whether a supervised chain can
drive an IDE chat agent, how (start a session, see it end, read its verdict), and builds it
if it is feasible.

## Success criteria

<!-- Draft — confirm or replace in session 1 (or move to a spec.md if scope grows). -->
- A written feasibility answer for Copilot Chat in VS Code: what can start a chat-agent
  session from a script, how the supervisor learns that the session ended and why, with
  evidence from live probes. Not assumptions.
- If feasible: a `--runtime` value accepted by `session-loop.sh` that runs at least two
  chained sessions in VS Code Copilot Chat with no hand-carried rollover, with tests, and
  with the support matrix in `docs/context-budget.md` updated. Works on macOS, Linux and
  WSL, or the gaps are documented.
- If not feasible: the blocker recorded, and the closest supported alternative documented
  (e.g. a semi-supervised "press Enter to start the next session in the IDE" mode).

## Files

- `next-session.md` — launcher (what to do next; replaced each rollover)
- `handoff.md` — ledger (what happened; newest block on top)
