# Catchup prompt — Trust Pyramid Review (paste into a new agent session)

We're resuming trust-pyramid-review. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode): all of them read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers, never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

**This item is closed. There is nothing to continue here.** Don't start new
work in this directory. The accepted ideas live on elsewhere:

- Backlog cards M58, M59, L152, L153 and L154
  (`docs/template-workspace-backlog.html`; grep the ID).
- `work/quality-gates/README.md` → "Incoming scope", with
  `quality-gates-input.md` here as its source.

If a session was launched on this item anyway, tell the user it is closed and
stop through `checkpoint`.

## Constraints already decided (do not re-litigate)

- The audit was research only. The rename is a separate, user-approved change.
- Don't recommend what the template already has (`source-notes.md` →
  "Already in the template").
- The talk's numbers are the speaker's claims. Captions are machine-translated,
  so don't quote proper nouns from them.

## Read these first, in order

1. `work/trust-pyramid-review/README.md`
2. `work/trust-pyramid-review/findings.md`
3. `work/trust-pyramid-review/handoff.md` (top block)
