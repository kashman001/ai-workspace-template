# Trust Pyramid Review — check Lauren Tan's "All Code Is Slop (Except Mine)" talk against the workspace

**Status:** Closed — all six verdicts accepted; work filed as backlog M58, M59, L152, L153, L154 and a `work/quality-gates/` input (s2). s2 started the follow-on `TF_` → `WORKSPACE_SESSION_` rename (see `next-session.md`).

Created by: free session — the user asked to study the talk and suggest what this workspace could adopt.

Governing skill(s): none (research notes per the `work/external-tools-review/` precedent); `research-wave` only if the user invokes it.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

A review of one conference talk: *All Code Is Slop (Except Mine)*, Lauren Tan,
SpaceXSI, AI Engineer channel, 17:31, uploaded 2026-11-14,
https://youtu.be/O_zcc6Xl12g. Its thesis is that you trust agents by
investing in their environment, in a fixed order: deterministic constraints
first, then verification, and written instructions last. This item checks
each of the talk's ideas against what the template already has and gives a
verdict on candidate gaps A–F. It is research only: real build work is filed
as backlog cards or spun out (gate guidance feeds `work/quality-gates/`).

## Success criteria

1. `findings.md` exists. For each gap A–F in `source-notes.md` it states what
   the template has today (with file pointers), the evidence that the gap is
   real or not (counts, command output), the cost of closing it, and a
   verdict: adopt / adapt / learn-from / skip.
2. Ideas the template already covers are listed with their pointers, so the
   review doesn't recommend duplicates (pstack verification skills, `retro`,
   `checkpoint` → "Promote a repeat to a check").
3. The user has dispositioned every verdict. Adopted items exist as backlog
   cards in `docs/template-workspace-backlog.html`, or as a written input to
   `work/quality-gates/`, each referenced from `findings.md`.
4. Claims taken from the talk are marked as the speaker's claims, not as
   measured facts. The source is auto-captions that look machine-translated
   (proper nouns are garbled), so quote ideas, not names.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
- `source-notes.md` — the talk's ideas, what the template already has, and the
  candidate gaps A–F with the first evidence found.
- `findings.md` — per-gap evidence and proposed verdicts A–F, with a disposition line each.
- `quality-gates-input.md` — gap E's product-repo points, to route into `work/quality-gates/` once approved.
