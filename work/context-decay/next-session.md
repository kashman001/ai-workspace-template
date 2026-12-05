# context-decay — next session

## Mission
Finish the context-decay explainer page (https://claude.ai/artifact/6iz8kc1PYDvVNZ3fyNeYGK, private) and settle its one unverified claim, then return the item to Dormant. The item's earlier dormant-watch items (externally gated) are unchanged — see `git show HEAD:work/context-decay/next-session.md` if needed.

## Read these, in order
1. `handoff.md` top block (session #7).
2. The live artifact (read_artifact / get_artifact on slug 2e5a65d1-e007-44df-aec0-76f85711ac6c) — edit it with edit_version; there is no current local copy.

## Do NOT reload
- docs/context-budget.md in full — the page's facts were already sourced from it; grep a section only if a card needs re-checking.

## State snapshot
- Branch main; only this item's ledger/launcher/README/decisions changed.
- Page versions: v4 live (1796477373-1ea3). v3 hero-label fix and v4 vendor cards (Gemini CLI, Antigravity, opencode) not visually verified.

## First actions
1. `scripts/context-budget.sh register --project context-decay`
2. `scripts/inbox.sh list --project context-decay` — handle every pending entry first; a pending `steer` overrides START HERE (change the work and the next launcher to match).
3. START HERE: open the artifact in Chrome (claude-in-chrome; it is an iframe — use the page's section nav links) and confirm the hero chart labels don't collide with the curves and that all seven vendor cards render under "Across vendors".
4. Ask the user, verbatim: "The Codex and Copilot CLI cards say unattended chains are supported — that's an inference (session-loop.sh takes --runtime; both have end-of-turn SIGTERM hooks) with no recorded live run. Keep it, soften it to 'supported by design, not yet run live', or verify with one `scripts/session-loop.sh <item> --runtime codex` run?" Apply the answer with edit_version.
   No human present: soften the wording (the safe default), note it in the ledger, and stop.
5. Add the artifact URL to `README.md`, set Status back to Dormant, then `checkpoint`.
