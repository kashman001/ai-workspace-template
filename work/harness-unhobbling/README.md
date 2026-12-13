# harness-unhobbling — Apply Anthropic's "Unhobbling agent harnesses" guidance to the template

**Status:** Active — plan 01-audit-and-trim, wave 5: fix PRs #92–#104 merged; next 24-reconcile-w5

Created by: free session — the user asked how the learnings from "You Can Finally Stop Babysitting Claude" (The AI Automators, 2026-12-11) and the Anthropic post it covers can be used in this workspace

Governing skill(s): `decision-log` (each keep/cut choice has a rejected alternative); `writing-for-agents` (before editing anything under `skills/`).

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

Anthropic's post (claude.dev, 2026-12-08) lists nine harness anti-patterns:
structure that helped older models but now adds cost without improving
results. The video runs Claude Code's `/doctor prompt-audit` on a large
instruction set. Its main finding is **drift**: instruction files that
contradict each other or the code. This item audits the template's own
instructions (`CONTEXT.md`, `skills/`, `docs/`, hooks and scripts) against
both. We keep what still earns its cost, cut or soften what doesn't, and
make drift detection recurring. It extends `work/harness-engineering/`,
which built the template's checks and drift sweeps.

## Success criteria

- One audit pass per zone, findings recorded in `findings.md`, each with a verdict (keep, soften, cut, or drift-fix) and a reason.
- Accepted changes merged as small PRs, each with a `Decision:` trailer; any rejected cut gets a Tier-2 note in `decisions.md`.
- The context-budget question (does WARN/STOP rollover act like the post's "undersized budget"?) has a written answer backed by ledger data or a probe, not opinion.
- Drift detection becomes a recurring check (or there's a recorded decision not to add one).
- Backlog cards opened or resolved for every template-level change.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
- `plans/01-audit-and-trim/` — the plan: wave 1 research, wave 2 user approval, fix waves added at reconcile.
- `audit/`, `findings/`, `findings.md` — audit output, per-node findings, merged verdicts (created as the plan runs).
- `source-notes.md` — the post and the video, summarized, mapped to this template. Read this instead of fetching them again.
