# Catchup prompt — Machine-switch sync (live Codex check)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Convention: docs/work-directory-conventions.md.

## >>> START HERE <<<

The item shipped (PR #113). One open point: does **Codex** show the `sync:` line our
SessionStart hook sends (`hookSpecificOutput.additionalContext`, envelope `hso-event`,
`scripts/hooks/context-budget-hook.sh` → `emit`)? Tests prove what we send, not what Codex does.

1. `scripts/context-budget.sh register --project machine-switch-sync`.
2. Build a throwaway checkout OUTSIDE the workspace (scratchpad): clone this repo, then
   `git reset --hard HEAD~1` on `main` so it is BEHIND `origin/main` by 1. Confirm
   `scripts/sync-check.sh` there prints `sync: BEHIND …`.
3. In that clone run Codex headless (`codex exec`, hooks from `.codex/config.toml`; trust the
   folder/hooks if asked — ask the user if a trust prompt needs a human). Prompt: "Quote exactly
   any line starting with `sync:` that you received as context at session start, or say NONE."
4. Result → `handoff.md` + backlog: shown = close the point; NONE = check whether Codex's
   SessionStart honours `additionalContext` (Codex docs/changelog), and fix or document
   (e.g. CONTEXT.md: Codex agents run `scripts/sync-check.sh` themselves). Test-first if code changes.
5. Never push; deliver via a PR only if the user asks. Delete the throwaway clone.
