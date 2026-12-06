# Catchup prompt — ide-supervised-sessions (paste into a new agent session)

We're resuming ide-supervised-sessions. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

Session 1 is interactive: the user is present. Settle scope before any build.

1. `scripts/context-budget.sh register --project ide-supervised-sessions`; then
   `scripts/inbox.sh list --project ide-supervised-sessions`.
2. Read the "Support matrix" and the Copilot VS Code rows in `docs/context-budget.md`
   (grep `Support matrix`, `copilot-vscode`). Read the session-loop usage header in
   `scripts/session-loop.sh`. Targeted reads only.
3. Grill the user (`grill-with-docs`, ONE question per turn, plain terms). Questions:
   - which IDE agents are in scope (Copilot Chat in VS Code first; others?);
   - what "supervised" must mean there (fully unattended, or Enter between sessions);
   - whether the draft README success criteria hold, and whether a `spec.md` is needed.
4. Research what can start and observe a VS Code chat-agent session from a script, from
   primary sources (VS Code / Copilot docs). Then probe it live. Record the findings in
   `feasibility.md`.

## Constraints already decided (do not re-litigate)

- Cross-platform: macOS, Linux, Windows = WSL. Portable BSD/GNU shell.
- Agent-agnostic: no Claude-only mechanism; vendor in-repo with provenance if needed.
- Never push `main`, merge, or delete branches; deliver via a `deliver/main-sNN` branch + PR.
- Locally run only the suites a change warrants; CI runs the full set.

## Read these first, in order

1. `work/ide-supervised-sessions/README.md`
2. `work/ide-supervised-sessions/handoff.md` (top block)
