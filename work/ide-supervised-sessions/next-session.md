# Catchup prompt — ide-supervised-sessions (paste into a new agent session)

> LAUNCHER: forward-only, replaced each rollover. History is in handoff.md.

## Mission
CLOSED 2026-12-08 (s5). Nothing to continue. Supervised VS Code chains ship for local
windows; remote windows are unsupported; the Dev Container hooks bug is upstream as
microsoft/vscode#352656.

## First actions
1. Do nothing unless the user asks to reopen this item; do not register on it otherwise.
   Possible reasons: #352656 gets a fix (verify with `upstream-devcontainer-trust/repro.sh`,
   see issue.md "Verifying a fix"); or the user wants L3–L9 / Linux desktop / WSL / SSH
   live checks.
2. Only once the user has asked to reopen:
   `scripts/context-budget.sh register --project ide-supervised-sessions`

## Read these, in order
1. handoff.md — top block (session 5)
