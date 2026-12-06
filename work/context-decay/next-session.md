> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in `handoff.md`
> (the append-only ledger). Convention: docs/work-directory-conventions.md.

# Next Session — context-decay

## Mission

**START HERE (s18) — interactive.** Ask the user, one at a time:
> "Did you push `main:deliver/main-s16` and open the PR? (local main was 10 ahead at s17's end)"

- If pushed: handle the PR review (body per the `pr` skill if one is needed); merging is the user's call.
- If not: remind them of `git push origin main:deliver/main-s16 && gh pr create --base main --head deliver/main-s16 --fill`.
- Also check VS Code was restarted (s17 found its process carrying the V9d env
  `CONTEXT_DUMB_ZONE_TOKENS=2000`): `ps eww -o command= -p $(pgrep -f "Visual Studio Code.app/Contents/MacOS/Code" | head -1) | tr ' ' '\n' | grep DUMB_ZONE` — empty means fixed.

Then, with the user's go, fix open item 1 (freshness-gate false positive) test-first.

**No human in the loop:** record status in the ledger and stop. Never merge, push to main, or delete branches unattended.

**Watch mode** (background): rollover-cost verdict in `savings-validation-2026-09-10.md`;
pursue or close is pending. Don't start it unasked.

## Read these, in order

1. This file.
2. TOP block of `handoff.md` (session #17).

## Do NOT reload

- `plan-snapshot-tool.md`, `context-decay-spec.md`, `docs/archive/context-budget-design.html`,
  `trim-estimates.md` — reference only.
- Gemini auth on this machine — settled dead ends (`docs/operational-knowledge.md`).
- Turn-1/standing-context trims — declined by user 2026-08-07.
- Copilot permission rules — settled (decisions.md s13, s14, s16, s17). VS Code rules live in
  User settings via `scripts/setup-vscode-rules.py` (setup.sh offers y/N); confirmed working s17.
- VS Code threshold=2000 — diagnosed s17: env leaked via `code .` from a V9d shell; runbook fixed.
- Explainer: `docs/context-budget-explainer.html` is the only copy.

## Open items

1. `launch-next-session.sh` freshness gate false-positive: VS Code agent-host "baseline checkpoint" commits (no branch, e.g. 6e5db97) trip `launcher_stale refs=unknown`. Fix: ignore commits not reachable from any ref.
2. `session-loop.sh` silently ignores `--runtime` when a command is already staged. Not fixed.
3. `launch-next-session.sh` clobbers exported `CONTEXT_DUMB_ZONE_*` on the unsupervised path. Not changed.
4. USER ACTION: the other machine needs `git reset --hard origin/main` + a git config email change.
5. Gemini live-response verification — needs a user `GEMINI_API_KEY`.
6. Not inventoried: ~28 `origin/*` branches.

## State snapshot

Branch `main`, 10 ahead of origin/main (fda7597 … 279cf5a + s17 rollover commit), nothing pushed
by agents. `ROLLOVER_RELAUNCH=manual`.

## First actions

1. `scripts/context-budget.sh register --project context-decay`.
2. `scripts/inbox.sh list --project context-decay`; handle every pending entry first. A pending
   `steer` overrides START HERE.
3. `git fetch -q origin && git status -sb` — if `deliver/main-s16` exists on origin, the user pushed;
   then pose the START HERE question.
