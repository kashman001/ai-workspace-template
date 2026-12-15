# Catchup prompt — vendored-prompt-audit

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover. History lives in `handoff.md`.

## >>> START HERE <<<

The audit is complete. No agent work is queued.

If the user asks to land fixes: take the chosen findings from `audit/vendored.md` and add each as a hunk in that skill's `workspace.patch` (or create one with an `Upstream:` line), per `skills/vendored-skills.md` → "Patched". Flags (findings 5–9 and 24–31) need the user's decision first. Then run `scripts/sync-vendored-skills.sh` to confirm the patches apply.
